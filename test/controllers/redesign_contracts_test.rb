require "test_helper"

class RedesignContractsTest < ActionDispatch::IntegrationTest
  MODERN_BROWSER = { "User-Agent" => "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36" }.freeze

  setup do
    @partner = Partner.create!(
      full_name: "Carlos Henrique de Souza",
      cpf: CPF.generate,
      registry_certificate: "66098",
      registry_certificate_expiration_date: Date.new(2034, 5, 6),
      address: "Rua das Flores, 10",
      filiation_number: "12345",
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

    @event = Event.create!(
      partner: @partner,
      weapon: @weapon,
      activity: "Treino",
      date: Time.zone.local(2040, 3, 10, 10, 30),
      ammo_amount: 10
    )
  end

  test "home keeps every existing destination and adds the records search" do
    get root_path, headers: MODERN_BROWSER

    assert_response :success
    assert_select "a[href=?]", fingerprint_verifications_path
    assert_select "a[href=?]", new_event_path(old_practice: true)
    assert_select "a[href=?]", new_weapon_path
    assert_select "a[href=?]", filter_events_path
    assert_select "a[href=?]", csv_filter_path
    assert_select "a[href=?]", last_records_path
    assert_select "a[href=?]", bulk_partners_path
    assert_select "form.searchbar[action=?]", last_records_path
  end

  test "fingerprint page keeps the stimulus targets" do
    get fingerprint_verifications_path, headers: MODERN_BROWSER

    assert_response :success
    assert_select "[data-controller~='fingerprint-search']"
    %w[loader error errorMessage noResults results resultsList].each do |target|
      assert_select "[data-fingerprint-search-target=?]", target
    end
    assert_select "[data-action='click->fingerprint-search#retry']", minimum: 3
  end

  test "habitualidade form keeps the dynamic practice hooks" do
    get new_event_path(old_practice: true), headers: MODERN_BROWSER

    assert_response :success
    assert_select "[data-controller~='nested-form']"
    assert_select "#weapons"
    assert_select "template#weapon-wrapper-template"
    assert_select "select.partner-select.select2"
    assert_select "select[name='practices[][activity]']"
    assert_select "select[name='practices[][weapon_id]']"
    assert_select "select[name='practices[][level]']", 2
    assert_select "input[name='practices[][ammo_amount]']", 2
    assert_select "button[data-action='nested-form#add']"
    assert_select "button[data-action='nested-form#remove']"
    assert_select "a[href=?]", new_partner_path
  end

  test "habitualidade form preselects the partner passed by the biometric result" do
    get new_event_path(partner_id: @partner.id), headers: MODERN_BROWSER

    assert_response :success
    assert_select "select[name='event[partner_id]'] option[selected][value=?]", @partner.id.to_s
    assert_select ".selected-partner", text: /#{Regexp.escape(@partner.full_name)}/
  end

  test "edit habitualidade keeps the level toggle" do
    get edit_event_path(@event), headers: MODERN_BROWSER

    assert_response :success
    assert_select "#edit-level-wrapper"
    assert_select "input[name='event[activity]'][oninput=?]", "toggleEditLevel(this)"
  end

  test "partner pages keep their flows" do
    get new_partner_path, headers: MODERN_BROWSER
    assert_response :success
    assert_select "form[action=?]", partners_path
    assert_select "a[href=?]", new_event_path(old_practice: true), text: "Voltar"

    get partner_path(@partner), headers: MODERN_BROWSER
    assert_response :success
    assert_select "turbo-frame#last_records"
    assert_select "a[href=?]", new_event_path(partner_id: @partner.id, return_to: partner_path(@partner))
    assert_select "a[href=?]", new_weapon_path(partner_id: @partner.id, return_to: partner_path(@partner))
    assert_select "a[href=?]", edit_partner_path(@partner)
    assert_select "a[href=?]", last_weapons_records_path(partner_id: @partner)
    assert_select "a[href=?]", last_events_records_path(partner_id: @partner.id)

    get edit_partner_path(@partner), headers: MODERN_BROWSER
    assert_response :success
    assert_select "form[action=?]", partner_path(@partner)
    assert_select "turbo-frame#last_records"

    get bulk_partners_path, headers: MODERN_BROWSER
    assert_response :success
    assert_select "form[action=?]", csv_create_partners_path
    assert_select "form[enctype='multipart/form-data']"
    assert_select "input[type=file][name=file]"
  end

  test "creates a partner and redirects to the partner page" do
    cpf = CPF.generate

    assert_difference "Partner.count", 1 do
      post partners_path, params: {
        partner: {
          full_name: "Novo Sócio Teste",
          cpf: cpf,
          registry_certificate: "80808",
          registry_certificate_expiration_date: Date.new(2036, 1, 1),
          address: "Rua Nova, 1",
          filiation_number: "80808",
          first_filiation_date: Date.new(2024, 1, 1)
        }
      }, headers: MODERN_BROWSER
    end

    assert_redirected_to partner_path(Partner.find_by!(cpf: cpf))
  end

  test "creates a partner and honors the return path" do
    post partners_path(return_to: new_weapon_path), params: {
      partner: {
        full_name: "Novo Sócio Retorno",
        cpf: CPF.generate,
        registry_certificate: "90909",
        registry_certificate_expiration_date: Date.new(2036, 1, 1),
        address: "Rua Retorno, 2",
        filiation_number: "90909",
        first_filiation_date: Date.new(2024, 1, 1)
      }
    }, headers: MODERN_BROWSER

    assert_redirected_to new_weapon_path
  end

  test "partner create ignores an unsafe return path" do
    cpf = CPF.generate

    post partners_path(return_to: "https://evil.example"), params: {
      partner: {
        full_name: "Sócio Retorno Inseguro",
        cpf: cpf,
        registry_certificate: "70707",
        registry_certificate_expiration_date: Date.new(2036, 1, 1),
        address: "Rua Insegura, 3",
        filiation_number: "70707",
        first_filiation_date: Date.new(2024, 1, 1)
      }
    }, headers: MODERN_BROWSER

    assert_redirected_to partner_path(Partner.find_by!(cpf: cpf))
  end

  test "events create redirects to safe return paths only" do
    practice = {
      date: "2040-03-10",
      weapon_id: @weapon.id,
      activity: "Treino",
      ammo_amount: 10
    }

    post events_path(return_to: "https://evil.example"), params: {
      event: { partner_id: @partner.id },
      practices: [ practice ]
    }, headers: MODERN_BROWSER
    assert_redirected_to root_path

    post events_path(return_to: partner_path(@partner)), params: {
      event: { partner_id: @partner.id },
      practices: [ practice ]
    }, headers: MODERN_BROWSER
    assert_redirected_to partner_path(@partner)
  end

  test "weapons create redirects to safe return paths only" do
    attributes = {
      partner_id: @partner.id,
      sigma: "SIGMA-2",
      serial_number: "SERIE-2",
      weapon_type: "pistola",
      brand: "Taurus",
      caliber: ".380",
      model: "T4",
      action: "semi-automático",
      bore_type: "raiada",
      authorized_use: "permitido",
      weapon_group: "ACRR"
    }

    post weapons_path, params: {
      weapon: attributes.merge(return_to: "https://evil.example")
    }, headers: MODERN_BROWSER
    assert_redirected_to root_path

    post weapons_path, params: {
      weapon: attributes.merge(return_to: partner_path(@partner))
    }, headers: MODERN_BROWSER
    assert_redirected_to partner_path(@partner)
  end

  test "csv and pdf pages keep their form contracts" do
    get csv_filter_path, headers: MODERN_BROWSER
    assert_response :success
    assert_select "form[action=?]", csv_generate_path
    assert_select "button[type=submit][name=period][value=last_two_days]"

    get filter_events_path, headers: MODERN_BROWSER
    assert_response :success
    assert_select "form[action=?][data-turbo=false]", generate_pdf_events_path
  end

  test "documents render without the application shell" do
    get generate_pdf_events_path, params: {
      annex: "b",
      registry_certificate: @partner.registry_certificate
    }, headers: MODERN_BROWSER

    assert_response :success
    assert_select "header.appbar", count: 0
    assert_select "h2", "ANEXO B"
  end
end
