require "test_helper"

class WeaponTest < ActiveSupport::TestCase
  setup do
    @partner = Partner.create!(
      full_name: "José da Silva Santos",
      cpf: "529.982.247-25",
      registry_certificate: "123456",
      registry_certificate_expiration_date: Date.new(2030, 5, 10),
      address: "Rua das Flores, 10",
      filiation_number: "98765",
      first_filiation_date: Date.new(2020, 1, 15)
    )
  end

  def build_weapon(**attrs)
    Weapon.new({
      partner: @partner, sigma: "123", serial_number: "ABC123", weapon_type: "pistola",
      brand: "Taurus", caliber: ".380 ACP", model: "PT", action: "semi-automático",
      bore_type: "raiada", authorized_use: "permitido", weapon_group: "ACRR"
    }.merge(attrs))
  end

  def suggestion(weapon_type:, bore_type:, caliber:, action: "repetição")
    build_weapon(weapon_type:, bore_type:, caliber:, action:).suggested_weapon_group
  end

  test "suggests ACLP for pistola lisa with Anexo A caliber" do
    assert_equal "ACLP", suggestion(weapon_type: "pistola", bore_type: "lisa", caliber: ".38 SPL")
  end

  test "suggests ACRR for pistola raiada with Anexo B caliber" do
    assert_equal "ACRR", suggestion(weapon_type: "pistola", bore_type: "raiada", caliber: "9x19mm")
  end

  test "suggests ALRP for carabina raiada with Anexo C caliber" do
    assert_equal "ALRP", suggestion(weapon_type: "carabina", bore_type: "raiada", caliber: ".22 Short")
  end

  test "suggests ALRSP for carabina raiada .22 LR semi-automático" do
    assert_equal "ALRSP", suggestion(weapon_type: "carabina", bore_type: "raiada", caliber: ".22 LR", action: "semi-automático")
  end

  test "suggests ALRR for carabina raiada with Anexo D caliber" do
    assert_equal "ALRR", suggestion(weapon_type: "carabina", bore_type: "raiada", caliber: ".44 Remington Magnum")
  end

  test "suggests ALLP for espingarda lisa with Anexo E caliber" do
    entry = WeaponCaliberCatalog.entries.find { |e| e["anexo"] == "E" }
    assert_equal "ALLP", suggestion(weapon_type: "espingarda", bore_type: "lisa", caliber: entry["nome"])
  end

  test "espingarda ignores the caliber and classifies repetition as permitida" do
    entry = WeaponCaliberCatalog.entries.find { |e| e["anexo"] == "F" }
    assert_equal "ALLP", suggestion(weapon_type: "espingarda", bore_type: "lisa", caliber: entry["nome"])
  end

  test ".357 MAG is ACRR for short raiada and ALRP for long raiada" do
    assert_equal "ACRR", suggestion(weapon_type: "revolver", bore_type: "raiada", caliber: ".357 MAG")
    assert_equal "ALRP", suggestion(weapon_type: "carabina", bore_type: "raiada", caliber: ".357 MAG")
  end

  test "9x19mm is ACRR for short raiada and ALRR for long raiada" do
    assert_equal "ACRR", suggestion(weapon_type: "pistola", bore_type: "raiada", caliber: "9x19mm")
    assert_equal "ALRR", suggestion(weapon_type: "carabina", bore_type: "raiada", caliber: "9x19mm")
  end

  test ".22 LR long raiada is ALRP for repetição and ALRSP for semi-automático" do
    assert_equal "ALRP", suggestion(weapon_type: "carabina", bore_type: "raiada", caliber: ".22 LR", action: "repetição")
    assert_equal "ALRSP", suggestion(weapon_type: "carabina", bore_type: "raiada", caliber: ".22 LR", action: "semi-automático")
  end

  test ".22 Short carabina semi-automático still follows the caliber" do
    assert_equal "ALRP", suggestion(weapon_type: "carabina", bore_type: "raiada", caliber: ".22 Short", action: "semi-automático")
  end

  test "semi-automático classifies espingarda as restrita but carabina follows the caliber" do
    entry = WeaponCaliberCatalog.entries.find { |e| e["anexo"] == "E" }

    assert_equal "ALLP", suggestion(weapon_type: "carabina", bore_type: "lisa", caliber: entry["nome"], action: "semi-automático")
    assert_equal "ALLR", suggestion(weapon_type: "espingarda", bore_type: "lisa", caliber: entry["nome"], action: "semi-automático")
  end

  test "semi-automático raiada splits carabina and espingarda" do
    assert_equal "ALRP", suggestion(weapon_type: "carabina", bore_type: "raiada", caliber: ".22 Short", action: "semi-automático")
    assert_equal "ALRR", suggestion(weapon_type: "espingarda", bore_type: "raiada", caliber: ".22 Short", action: "semi-automático")
  end

  test "espingarda semi-automático with caliber outside catalog uses the bore" do
    assert_equal "ALLR", suggestion(weapon_type: "espingarda", bore_type: "lisa", caliber: "calibre inventado", action: "semi-automático")
    assert_equal "ALRR", suggestion(weapon_type: "espingarda", bore_type: "raiada", caliber: "calibre inventado", action: "semi-automático")
  end

  test "carabina with caliber outside catalog has no suggestion" do
    assert_nil suggestion(weapon_type: "carabina", bore_type: "raiada", caliber: "calibre inventado", action: "semi-automático")
  end

  test ".22 LR long raiada semi-automático stays ALRSP for espingarda" do
    assert_equal "ALRSP", suggestion(weapon_type: "espingarda", bore_type: "raiada", caliber: ".22 LR", action: "semi-automático")
  end

  test "semi-automático long raiada with an ALRR caliber stays ALRR" do
    assert_equal "ALRR", suggestion(weapon_type: "carabina", bore_type: "raiada", caliber: "9x19mm", action: "semi-automático")
  end

  test "semi-automático does not change short weapon groups" do
    assert_equal "ACLP", suggestion(weapon_type: "pistola", bore_type: "lisa", caliber: ".38 SPL", action: "semi-automático")
    assert_equal "ACRR", suggestion(weapon_type: "revolver", bore_type: "raiada", caliber: "9x19mm", action: "semi-automático")
  end

  test "pistola raiada with Anexo A caliber is still ACLP" do
    assert_equal "ACLP", suggestion(weapon_type: "pistola", bore_type: "raiada", caliber: ".38 SPL")
  end

  test "revolver ignores the bore type for the short group" do
    assert_equal "ACLP", suggestion(weapon_type: "revolver", bore_type: "raiada", caliber: ".38 SPL")
    assert_equal "ACRR", suggestion(weapon_type: "revolver", bore_type: "lisa", caliber: "9x19mm")
  end

  test "carabina uses the selected bore type for the long group" do
    assert_equal "ALLP", suggestion(weapon_type: "carabina", bore_type: "lisa", caliber: ".22 Short")
    assert_equal "ALLR", suggestion(weapon_type: "carabina", bore_type: "lisa", caliber: "9x19mm")
  end

  test "espingarda ignores the caliber when classifying permitida" do
    assert_equal "ALLP", suggestion(weapon_type: "espingarda", bore_type: "lisa", caliber: "9x19mm")
    assert_equal "ALRP", suggestion(weapon_type: "espingarda", bore_type: "raiada", caliber: "9x19mm")
  end

  test "espingarda semi-automático is restrita even for a permitido caliber" do
    entry = WeaponCaliberCatalog.entries.find { |e| e["anexo"] == "E" }

    assert_equal "ALLR", suggestion(weapon_type: "espingarda", bore_type: "lisa", caliber: entry["nome"], action: "semi-automático")
  end

  test ".22 LR semi-automático is ALRSP regardless of the bore" do
    %w[carabina espingarda].each do |type|
      %w[lisa raiada].each do |bore|
        assert_equal "ALRSP", suggestion(weapon_type: type, bore_type: bore, caliber: ".22 LR", action: "semi-automático")
      end
    end
  end

  test "form catalog exposes the use of each caliber" do
    entry = WeaponCaliberCatalog.as_json_for_form.find { |e| e["nome"] == ".38 SPL" && e["porte"] == "curta" }

    assert_equal "permitido", entry["uso"]
  end

  test "no suggestion for caliber outside the catalog" do
    assert_nil suggestion(weapon_type: "pistola", bore_type: "raiada", caliber: "calibre inventado")
  end

  test "create without weapon_group fails" do
    weapon = build_weapon(weapon_group: nil)

    assert_not weapon.save
    assert weapon.errors.of_kind?(:weapon_group, :blank)
  end

  test "create with invalid weapon_group fails" do
    assert_not build_weapon(weapon_group: "XXXX").save
  end

  test "create with caliber outside the catalog and a group saves" do
    assert build_weapon(caliber: "calibre inventado", weapon_group: "ACRR").save
  end

  test "authorized_use diverging from the group still saves" do
    assert build_weapon(weapon_group: "ACRR", authorized_use: "permitido").save
  end

  test "authorized_use_for_group is restrito for groups ending in R" do
    assert_equal "restrito", Weapon.authorized_use_for_group("ACRR")
    assert_equal "restrito", Weapon.authorized_use_for_group("ALRR")
    assert_equal "permitido", Weapon.authorized_use_for_group("ACLP")
    assert_equal "permitido", Weapon.authorized_use_for_group("ALRSP")
  end

  test "update of legacy weapon without group and with free caliber saves" do
    weapon = build_weapon(caliber: "calibre inventado", weapon_group: nil)
    weapon.save!(validate: false)

    assert weapon.update(brand: "CBC")
    assert_equal "calibre inventado", weapon.reload.caliber
  end
end
