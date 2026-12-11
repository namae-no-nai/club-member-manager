class Event < ApplicationRecord
  SUGGESTED_ACTIVITIES = [
    "Treino",
    "Competição",
    "Outros"
  ]

  LEVELS = %w[Municipal Regional].freeze

  belongs_to :partner
  belongs_to :weapon

  validates :partner_id, :activity, :weapon_id, :date,
            :ammo_amount, :sheet, presence: true
  validates :ammo_amount,
             numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :sheet, numericality: { only_integer: true, equal_to: 1 }
  validates :level, presence: true, on: :create, if: -> { activity == "Competição" }
  validates :level, inclusion: { in: LEVELS }, allow_blank: true

  before_validation { self.sheet ||= 1 }
  before_validation :set_level

  def self.suggested_activities
    SUGGESTED_ACTIVITIES
  end

  private

  def set_level
    if activity == "Treino"
      self.level = "Municipal"
    elsif activity != "Competição"
      self.level = nil
    end
  end
end
