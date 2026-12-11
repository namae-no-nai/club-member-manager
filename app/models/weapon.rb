class Weapon < ApplicationRecord
  SUGGESTED_ACTIONS = [
    "semi-automático",
    "repetição",
    "outros"
  ].freeze

  WEAPON_GROUPS = %w[ACLP ACRR ALRP ALRSP ALRR ALLP ALLR].freeze
  WEAPON_GROUP_DESCRIPTIONS = {
    "ACLP" => "Arma curta lisa permitida",
    "ACRR" => "Arma curta raiada restrita",
    "ALRP" => "Arma longa raiada permitida",
    "ALRSP" => "Arma longa raiada semi-automática permitida",
    "ALRR" => "Arma longa raiada restrita",
    "ALLP" => "Arma longa lisa permitida",
    "ALLR" => "Arma longa lisa restrita"
  }.freeze
  RIMFIRE_SEMI_AUTO_CALIBER = ".22 LR".freeze
  SEMI_AUTO_ACTION = "semi-automático".freeze

  enum :weapon_type, {
    pistola: 0,
    revolver: 1,
    carabina: 2,
    espingarda: 3
  }

  enum :bore_type, {
    raiada: 0,
    lisa: 1
  }

  enum :authorized_use, {
    permitido: 0,
    restrito: 1
  }

  validates :partner_id, :sigma, :serial_number, :weapon_type, :brand, :caliber,
            :model, :action, :bore_type, :authorized_use, presence: true
  validates :weapon_group, presence: true, on: :create
  validates :weapon_group, inclusion: { in: WEAPON_GROUPS }, allow_blank: true

  has_many :events
  belongs_to :partner

  scope :available, ->(partner) {
    club_id = Partner.club&.id
    partner_id = partner&.id

    where(partner_id: [ partner_id, club_id ].compact)
      .where(archived_at: nil)
      .order(Arel.sql("CASE WHEN partner_id = #{sanitize_sql(club_id)} THEN 1 ELSE 0 END, id"))
  }

  scope :active, -> { where(archived_at: nil) }

  def to_h
    { id:, friendly_name: }
  end

  def friendly_name
    prefix = partner_id == Partner.club&.id ? "🏛️ [CLUBE] " : ""
    "#{prefix}#{weapon_type.humanize} - #{caliber} - #{brand} - #{model}"
  end

  def porte
    return if weapon_type.blank?

    weapon_type.in?(%w[pistola revolver]) ? "curta" : "longa"
  end

  def suggested_weapon_group
    return if weapon_type.blank?

    case weapon_type
    when "pistola", "revolver"
      short_weapon_group
    when "carabina"
      carabina_weapon_group
    when "espingarda"
      espingarda_weapon_group
    end
  end

  def self.suggested_actions
    SUGGESTED_ACTIONS
  end

  def self.weapon_group_options
    WEAPON_GROUPS.map do |group|
      [ "#{group} - #{WEAPON_GROUP_DESCRIPTIONS.fetch(group)}", group ]
    end
  end

  def self.authorized_use_for_group(group)
    group.to_s.end_with?("R") ? "restrito" : "permitido"
  end

  private

  def short_weapon_group
    WeaponCaliberCatalog.find(caliber: caliber, porte: "curta")&.fetch("grupo")
  end

  def carabina_weapon_group
    return "ALRSP" if alrsp?

    entry = WeaponCaliberCatalog.find(caliber: caliber, porte: "longa")
    return unless entry

    long_weapon_group(entry["uso"])
  end

  def espingarda_weapon_group
    return "ALRSP" if alrsp?

    long_weapon_group(action == SEMI_AUTO_ACTION ? "restrito" : "permitido")
  end

  def alrsp?
    caliber == RIMFIRE_SEMI_AUTO_CALIBER &&
      action == SEMI_AUTO_ACTION
  end

  def long_weapon_group(uso)
    return if bore_type.blank?

    prefix = bore_type == "lisa" ? "ALL" : "ALR"
    suffix = uso == "restrito" ? "R" : "P"
    "#{prefix}#{suffix}"
  end
end
