require "test_helper"

class EventTest < ActiveSupport::TestCase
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

    @weapon = Weapon.create!(
      partner: @partner,
      sigma: "SIGMA-1",
      serial_number: "SERIE-1",
      weapon_type: "pistola",
      brand: "Taurus",
      caliber: ".380",
      model: "T4",
      action: "semi-automático",
      bore_type: "raiada",
      authorized_use: "permitido",
      weapon_group: "ACRR"
    )
  end

  test "treino define o nível Municipal automaticamente" do
    event = build_event(activity: "Treino")

    assert event.save
    assert_equal "Municipal", event.level
  end

  test "competição nova sem nível é inválida" do
    event = build_event(activity: "Competição")

    assert_not event.valid?
    assert event.errors[:level].any?
  end

  test "competição nova com nível Regional é válida" do
    event = build_event(activity: "Competição", level: "Regional")

    assert event.valid?
    assert event.save
    assert_equal "Regional", event.level
  end

  test "atividade Outros não define nível" do
    event = build_event(activity: "Outros")

    assert event.save
    assert_nil event.level
  end

  test "atividade customizada não define nível" do
    event = build_event(activity: "Tiro recreativo")

    assert event.save
    assert_nil event.level
  end

  test "competição antiga pode ser atualizada sem nível" do
    event = build_event(activity: "Competição", level: "Municipal")
    assert event.save

    assert event.update(level: nil)
    assert_nil event.reload.level
  end

  private

  def build_event(activity:, level: nil)
    Event.new(
      partner: @partner,
      weapon: @weapon,
      activity: activity,
      level: level,
      date: Time.zone.local(2024, 5, 1, 10, 30),
      ammo_amount: 10
    )
  end
end
