require "test_helper"

class WeaponsControllerTest < ActionDispatch::IntegrationTest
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

  test "new selects pistola and permitido by default" do
    get new_weapon_path, headers: MODERN_BROWSER

    assert_response :success
    assert_select "select[name='weapon[weapon_type]'] option[selected][value=pistola]"
    assert_select "select[name='weapon[authorized_use]'] option[selected][value=permitido]"
  end

  test "create with invalid weapon re-renders keeping chosen weapon_type and authorized_use" do
    assert_no_difference "Weapon.count" do
      post weapons_path, params: { weapon: {
        partner_id: @partner.id, sigma: "", serial_number: "ABC123", weapon_type: "carabina",
        brand: "Taurus", caliber: ".38", model: "T4", action: "repetição",
        bore_type: "raiada", authorized_use: "restrito"
      } }, headers: MODERN_BROWSER
    end

    assert_response :unprocessable_entity
    assert_select "select[name='weapon[weapon_type]'] option[selected]", 1
    assert_select "select[name='weapon[weapon_type]'] option[selected][value=carabina]"
    assert_select "select[name='weapon[authorized_use]'] option[selected]", 1
    assert_select "select[name='weapon[authorized_use]'] option[selected][value=restrito]"
  end

  def weapon_params(**overrides)
    { partner_id: @partner.id, sigma: "123", serial_number: "ABC123", weapon_type: "pistola",
      brand: "Taurus", caliber: "calibre inventado", model: "T4", action: "semi-automático",
      bore_type: "raiada", authorized_use: "restrito", weapon_group: "ACRR" }.merge(overrides)
  end

  test "create without weapon_group re-renders with error keeping typed caliber and use" do
    assert_no_difference "Weapon.count" do
      post weapons_path, params: { weapon: weapon_params(weapon_group: "") }, headers: MODERN_BROWSER
    end

    assert_response :unprocessable_entity
    assert_select "li", text: "Grupo da arma não pode ficar em branco"
    assert_select "select[name='weapon[caliber]'] option[selected][value='calibre inventado']"
    assert_select "select[name='weapon[authorized_use]'] option[selected][value=restrito]"
  end

  test "create re-render keeps typed custom action selected as outros" do
    post weapons_path, params: { custom_action: "bomba", weapon: weapon_params(sigma: "", action: "outros") }, headers: MODERN_BROWSER

    assert_response :unprocessable_entity
    assert_select "select[name='weapon[action]'] option[selected][value=outros]"
    assert_select "input[name=custom_action][value=bomba]"
  end

  test "create with typed caliber and group saves" do
    assert_difference "Weapon.count", 1 do
      post weapons_path, params: { weapon: weapon_params }, headers: MODERN_BROWSER
    end

    assert_equal "ACRR", Weapon.last.weapon_group
  end

  test "create redirects to a safe local return path" do
    post weapons_path, params: { weapon: weapon_params(return_to: "/events") }, headers: MODERN_BROWSER

    assert_redirected_to "/events"
  end

  test "create falls back to root for unsafe return paths" do
    [ "https://evil.example", "evil.example", "//evil.example" ].each do |return_to|
      assert_difference "Weapon.count", 1 do
        post weapons_path, params: { weapon: weapon_params(return_to: return_to) }, headers: MODERN_BROWSER
      end

      assert_redirected_to root_path
    end
  end

  test "create re-render keeps chosen weapon_group" do
    post weapons_path, params: { weapon: weapon_params(sigma: "", weapon_group: "ALLR") }, headers: MODERN_BROWSER

    assert_select "select[name='weapon[weapon_group]'] option[selected][value=ALLR]"
  end

  test "edit and update of legacy weapon keep the free caliber" do
    weapon = Weapon.new(weapon_params(weapon_group: nil).merge(partner: @partner).except(:partner_id))
    weapon.save!(validate: false)

    get edit_weapon_path(weapon), headers: MODERN_BROWSER
    assert_response :success
    assert_select "select[name='weapon[caliber]'] option[selected][value='calibre inventado']"

    patch weapon_path(weapon), params: { weapon: { brand: "CBC", caliber: "calibre inventado" } }, headers: MODERN_BROWSER
    assert_redirected_to root_path
    assert_equal "calibre inventado", weapon.reload.caliber
    assert_equal "CBC", weapon.brand
  end

  def legacy_weapon(**attrs)
    Weapon.new(weapon_params(weapon_type: "pistola", bore_type: "lisa", caliber: ".38 SPL", weapon_group: nil)
      .merge(attrs).merge(partner: @partner).except(:partner_id)).tap { |w| w.save!(validate: false) }
  end

  AUTOFILL_NOTICE = "Grupo preenchido automaticamente pela sugestão. Confira antes de salvar.".freeze

  test "edit prefills empty group with the suggestion and warns, without persisting" do
    weapon = legacy_weapon

    get edit_weapon_path(weapon), headers: MODERN_BROWSER

    assert_select "select[name='weapon[weapon_group]'] option[selected][value=ACLP]"
    assert_select "[data-weapon-group-target=suggestion]", text: AUTOFILL_NOTICE
    assert_select "select[name='weapon[authorized_use]'] option[selected][value=permitido]"
    assert_nil weapon.reload.weapon_group
  end

  test "edit autofill syncs authorized use with a restricted suggested group" do
    weapon = legacy_weapon(caliber: "9x19mm", bore_type: "raiada", authorized_use: "permitido")

    get edit_weapon_path(weapon), headers: MODERN_BROWSER

    assert_select "select[name='weapon[weapon_group]'] option[selected][value=ACRR]"
    assert_select "[data-weapon-group-target=suggestion]", text: AUTOFILL_NOTICE
    assert_select "select[name='weapon[authorized_use]'] option[selected][value=restrito]"
    assert_nil weapon.reload.weapon_group
  end

  test "edit keeps a different group and shows the suggestion" do
    weapon = legacy_weapon(weapon_group: "ACRR")

    get edit_weapon_path(weapon), headers: MODERN_BROWSER

    assert_select "select[name='weapon[weapon_group]'] option[selected][value=ACRR]"
    assert_select "[data-weapon-group-target=suggestion]", text: "Sugestão: ACLP"
  end

  test "edit with caliber outside the catalog leaves group empty and no notice" do
    weapon = legacy_weapon(caliber: "calibre inventado")

    get edit_weapon_path(weapon), headers: MODERN_BROWSER

    assert_select "select[name='weapon[weapon_group]'] option[selected]", 0
    assert_select "[data-weapon-group-target=suggestion]", text: ""
  end

  test "update with the suggested group persists it" do
    weapon = legacy_weapon

    patch weapon_path(weapon), params: { weapon: { weapon_group: "ACLP" } }, headers: MODERN_BROWSER

    assert_equal "ACLP", weapon.reload.weapon_group
  end

  test "update re-render does not autofill an explicitly empty group" do
    weapon = legacy_weapon

    patch weapon_path(weapon), params: { weapon: { weapon_group: "", sigma: "" } }, headers: MODERN_BROWSER

    assert_select "select[name='weapon[weapon_group]'] option[selected]", 0
    assert_select "[data-weapon-group-target=suggestion]", text: "Sugestão: ACLP"
  end

  WEAPON_GROUP_FIELDS = %w[weapon_type caliber action bore_type weapon_group authorized_use].freeze

  FIELD_ORDER = %w[
    weapon[partner_id] weapon[sigma] weapon[serial_number] weapon[brand] weapon[model]
    weapon[weapon_type] weapon[bore_type] weapon[caliber] weapon[action] custom_action
    weapon[weapon_group] weapon[authorized_use]
  ].freeze

  def assert_form_order_and_labels
    names = css_select("form select, form input").map { |e| e["name"] } & FIELD_ORDER
    assert_equal FIELD_ORDER, names
    assert_select "label[for=weapon_bore_type]", text: "Alma"
    assert_select "label[for=weapon_authorized_use]", text: "Uso autorizado"
    assert_select "fieldset#weapon-section-socio legend", text: "Sócio"
    assert_select "fieldset#weapon-section-identificacao legend", text: "Identificação da arma"
    assert_select "fieldset#weapon-section-classificacao legend", text: "Classificação"
    assert_select "fieldset#weapon-section-classificacao select[name='weapon[caliber]']", 1
    assert_select "fieldset#weapon-section-classificacao select[name='weapon[weapon_group]']", 1
    assert_select "select[name='weapon[weapon_group]'] option[value=ALRP]", text: "ALRP - Arma longa raiada permitida"
    assert_select "select[name='weapon[weapon_group]'] option[value=ALRSP]", text: "ALRSP - Arma longa raiada semi-automática permitida"
    assert_select "fieldset#weapon-section-socio select[name='weapon[partner_id]']", 1
  end

  test "new orders fields and labels bore_type and authorized_use" do
    get new_weapon_path, headers: MODERN_BROWSER

    assert_form_order_and_labels
  end

  test "edit orders fields and labels bore_type and authorized_use" do
    weapon = Weapon.new(weapon_params.merge(partner: @partner).except(:partner_id))
    weapon.save!

    get edit_weapon_path(weapon), headers: MODERN_BROWSER

    assert_form_order_and_labels
  end

  test "new has all weapon-group targets inside the weapon-group controller element" do
    get new_weapon_path, headers: MODERN_BROWSER

    WEAPON_GROUP_FIELDS.each do |field|
      assert_select "[data-controller~='weapon-group'] select[name='weapon[#{field}]']", 1
    end
  end

  test "edit has all weapon-group targets inside the weapon-group controller element" do
    weapon = Weapon.new(weapon_params.merge(partner: @partner).except(:partner_id))
    weapon.save!

    get edit_weapon_path(weapon), headers: MODERN_BROWSER

    WEAPON_GROUP_FIELDS.each do |field|
      assert_select "[data-controller~='weapon-group'] select[name='weapon[#{field}]']", 1
    end
  end

  test "new Voltar link ignores an unsafe return_to" do
    get new_weapon_path(return_to: "javascript:alert(1)"), headers: MODERN_BROWSER

    assert_select "a[href='/']", text: "Voltar"
  end

  test "new Voltar link uses a local return_to" do
    get new_weapon_path(return_to: "/partners/1"), headers: MODERN_BROWSER

    assert_select "a[href='/partners/1']", text: "Voltar"
  end

  test "partners new and events new Voltar links ignore an unsafe return_to" do
    get new_partner_path(return_to: "javascript:alert(1)"), headers: MODERN_BROWSER
    assert_select "a[href^='javascript']", 0
    assert_select "a[href='/events/new?old_practice=true']", text: "Voltar"

    get new_event_path(return_to: "javascript:alert(1)", partner_id: @partner.id), headers: MODERN_BROWSER
    assert_select "a[href^='javascript']", 0
    assert_select "a[href='/']", text: "Voltar"
  end
end
