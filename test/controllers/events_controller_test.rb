require "test_helper"

class EventsControllerTest < ActionDispatch::IntegrationTest
  MODERN_BROWSER = { "User-Agent" => "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36" }.freeze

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

  test "filter renders the annex options with Anexo E checked by default" do
    get filter_events_path, headers: MODERN_BROWSER

    assert_response :success
    assert_select "input[type=radio][name=annex]", 3
    assert_select "input[type=radio][name=annex][value=e][checked]"
    assert_select "input[type=radio][name=annex][value=b][checked]", false
    assert_select "input[type=radio][name=annex][value=csv][checked]", false
    assert_select "#partner-search-fields"
    assert_select "#partner-search-hint"
    assert_select "#annex-period-fields"
    assert_select "form[data-turbo=false]"
    assert_select "input[type=submit][data-disable-with]", false
  end

  test "filter checks Anexo B when annex=b" do
    get filter_events_path(annex: "b"), headers: MODERN_BROWSER

    assert_response :success
    assert_select "input[type=radio][name=annex][value=b][checked]"
    assert_select "input[type=radio][name=annex][value=e][checked]", false
    assert_select "input[type=radio][name=annex][value=csv][checked]", false
  end

  test "filter checks CSV when annex=csv" do
    get filter_events_path(annex: "csv"), headers: MODERN_BROWSER

    assert_response :success
    assert_select "input[type=radio][name=annex][value=csv][checked]"
    assert_select "input[type=radio][name=annex][value=e][checked]", false
    assert_select "input[type=radio][name=annex][value=b][checked]", false
  end

  test "generate_pdf annex b finds partner by registry certificate" do
    get generate_pdf_events_path, params: { annex: "b", registry_certificate: "123456" }, headers: MODERN_BROWSER

    assert_response :success
    assert_select "h2", "ANEXO B"
    assert_select "strong", "José da Silva Santos"
    assert_select "td", /10\/05\/2030/
    assert_select "td", /15\/01\/2020/
    assert_select "p", /Tel\. \(11\) 3667-4434/
  end

  test "generate_pdf annex b finds partner by filiation number" do
    get generate_pdf_events_path, params: { annex: "b", filiation_number: "98765" }, headers: MODERN_BROWSER

    assert_response :success
    assert_select "strong", "José da Silva Santos"
  end

  test "generate_pdf annex b redirects with alert when no field is given" do
    get generate_pdf_events_path, params: { annex: "b" }, headers: MODERN_BROWSER

    assert_redirected_to filter_events_path(annex: "b")
    assert_equal "Por favor, preencha o Certificado de Registro ou o Número de Filiação", flash[:alert]
  end

  test "generate_pdf annex b redirects with alert when partner does not exist" do
    get generate_pdf_events_path, params: { annex: "b", registry_certificate: "000" }, headers: MODERN_BROWSER

    assert_redirected_to filter_events_path(annex: "b")
    assert_equal "Praticante não encontrado", flash[:alert]
  end

  test "generate_pdf annex b renders when optional partner fields are nil" do
    partner = Partner.create!(cpf: "111.444.777-35", registry_certificate: "555")

    get generate_pdf_events_path, params: { annex: "b", registry_certificate: partner.registry_certificate }, headers: MODERN_BROWSER

    assert_response :success
    assert_select "h2", "ANEXO B"
  end

  test "generate_pdf annex e renders the habituality annex for a period" do
    get generate_pdf_events_path, params: {
      registry_certificate: "123456",
      "[start_date(1i)]" => "2024", "[start_date(2i)]" => "1", "[start_date(3i)]" => "1",
      "[end_date(1i)]" => "2024", "[end_date(2i)]" => "12", "[end_date(3i)]" => "31"
    }, headers: MODERN_BROWSER

    assert_response :success
    assert_select "h2", /ANEXO E/
  end

  test "create persists the chosen level for competição" do
    weapon = create_weapon

    assert_difference "Event.count", 1 do
      post events_path, params: {
        event: { partner_id: @partner.id },
        practices: [ practice_params(weapon, activity: "Competição", level: "Regional") ]
      }, headers: MODERN_BROWSER
    end

    assert_redirected_to root_path
    assert_equal "Regional", Event.last.level
  end

  test "create defaults treino to Municipal level" do
    weapon = create_weapon

    assert_difference "Event.count", 1 do
      post events_path, params: {
        event: { partner_id: @partner.id },
        practices: [ practice_params(weapon, activity: "Treino") ]
      }, headers: MODERN_BROWSER
    end

    assert_equal "Municipal", Event.last.level
  end

  test "create redirects to a safe local return path" do
    weapon = create_weapon

    post events_path, params: {
      event: { partner_id: @partner.id },
      practices: [ practice_params(weapon, activity: "Treino") ],
      return_to: "/records"
    }, headers: MODERN_BROWSER

    assert_redirected_to "/records"
  end

  test "create falls back to root for unsafe return paths" do
    weapon = create_weapon

    [ "https://evil.example", "evil.example", "//evil.example" ].each do |return_to|
      post events_path, params: {
        event: { partner_id: @partner.id },
        practices: [ practice_params(weapon, activity: "Treino") ],
        return_to: return_to
      }, headers: MODERN_BROWSER

      assert_redirected_to root_path
    end
  end

  test "update persists the chosen level for competição" do
    weapon = create_weapon
    event = Event.create!(
      partner: @partner,
      weapon: weapon,
      activity: "Competição",
      level: "Municipal",
      date: Time.zone.local(2024, 5, 1, 10, 30),
      ammo_amount: 10
    )

    patch event_path(event), params: {
      event: { activity: "Competição", level: "Regional" }
    }, headers: MODERN_BROWSER

    assert_redirected_to events_path
    assert_equal "Regional", event.reload.level
  end

  test "new renders the level select in every practice block" do
    get new_event_path, headers: MODERN_BROWSER

    assert_response :success
    assert_select "select[name='practices[][level]']", 2
    assert_select "select[name='practices[][level]'] option[value=Municipal]", 2
    assert_select "select[name='practices[][level]'] option[value=Regional]", 2
  end

  test "edit renders the selected level" do
    weapon = create_weapon
    event = Event.create!(
      partner: @partner,
      weapon: weapon,
      activity: "Competição",
      level: "Regional",
      date: Time.zone.local(2024, 5, 1, 10, 30),
      ammo_amount: 10
    )

    get edit_event_path(event), headers: MODERN_BROWSER

    assert_response :success
    assert_select "select[name='event[level]'] option[selected][value=Regional]"
  end

  private

  def create_weapon
    Weapon.create!(
      partner: @partner,
      sigma: "123",
      serial_number: "ABC123",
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

  def practice_params(weapon, activity:, level: nil)
    {
      "date(1i)" => "2024", "date(2i)" => "5", "date(3i)" => "1",
      "date(4i)" => "10", "date(5i)" => "30",
      "weapon_id" => weapon.id,
      "activity" => activity,
      "ammo_amount" => 10,
      "level" => level
    }
  end
end
