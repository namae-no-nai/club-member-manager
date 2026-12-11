require "test_helper"

class RecordsControllerTest < ActionDispatch::IntegrationTest
  MODERN_BROWSER = { "User-Agent" => "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36" }.freeze

  setup do
    @partner = Partner.create!(
      full_name: "Maria Aparecida Souza",
      cpf: CPF.generate,
      registry_certificate: "70001",
      registry_certificate_expiration_date: Date.new(2035, 4, 1),
      address: "Rua A, 10",
      filiation_number: "55001",
      first_filiation_date: Date.new(2021, 2, 3)
    )

    @other_partner = Partner.create!(
      full_name: "João Batista Lima",
      cpf: CPF.generate,
      registry_certificate: "70002",
      registry_certificate_expiration_date: Date.new(2035, 4, 1),
      address: "Rua B, 20",
      filiation_number: "55002",
      first_filiation_date: Date.new(2021, 2, 3)
    )

    @weapon = Weapon.create!(
      partner: @partner,
      sigma: "SIGMA-700",
      serial_number: "SERIE-700",
      weapon_type: "pistola",
      brand: "Taurus",
      caliber: ".380",
      model: "T4",
      action: "semi-automático",
      bore_type: "raiada",
      authorized_use: "permitido",
      weapon_group: "ACRR"
    )

    @event = Event.create!(
      partner: @partner,
      weapon: @weapon,
      activity: "Treino",
      date: Time.zone.local(2040, 3, 10, 10, 30),
      ammo_amount: 10
    )
  end

  test "last_records renders the records tabs and the partner list by default" do
    get last_records_path, headers: MODERN_BROWSER

    assert_response :success
    assert_select "turbo-frame#last_records"
    assert_select "[data-records-tabs] a.tab", 3
    assert_select "table.data-table"
    assert_select "strong", text: "Maria Aparecida Souza"
    assert_select "strong", text: "João Batista Lima"
  end

  test "last_records filters partners by name" do
    get last_records_path(search: "Maria"), headers: MODERN_BROWSER

    assert_response :success
    assert_select "strong", text: "Maria Aparecida Souza"
    assert_select "strong", text: "João Batista Lima", count: 0
  end

  test "last_records opens the weapons tab and lists weapons globally" do
    get last_records_path(tab: "armas"), headers: MODERN_BROWSER

    assert_response :success
    assert_select "turbo-frame#last_records"
    assert_select "td", text: "SERIE-700"
    assert_select "td", text: "Maria Aparecida Souza"
  end

  test "last_records weapons tab filters by serial number" do
    get last_records_path(tab: "armas", search: "SERIE-700"), headers: MODERN_BROWSER

    assert_response :success
    assert_select "td", text: "SERIE-700"
  end

  test "last_records opens the events tab and lists habitualidades" do
    get last_records_path(tab: "habitualidades"), headers: MODERN_BROWSER

    assert_response :success
    assert_select "turbo-frame#last_records"
    assert_select "td", text: "SERIE-700"
  end

  test "last_partner_records responds with the turbo frame only" do
    get last_partner_records_path, headers: MODERN_BROWSER

    assert_response :success
    assert_select "turbo-frame#last_records"
    assert_select "header.appbar", count: 0
  end

  test "last_weapons_records scopes weapons to the given partner" do
    get last_weapons_records_path(partner_id: @partner.id), headers: MODERN_BROWSER

    assert_response :success
    assert_select "turbo-frame#last_records"
    assert_select "td", text: "SERIE-700"
  end

  test "archiving a weapon from the global list returns to the records page" do
    patch archive_weapon_path(@weapon), headers: MODERN_BROWSER

    assert_redirected_to last_records_path(tab: "armas")
  end

  test "last_events_records responds with the turbo frame only" do
    get last_events_records_path, headers: MODERN_BROWSER

    assert_response :success
    assert_select "turbo-frame#last_records"
    assert_select "header.appbar", count: 0
  end
end
