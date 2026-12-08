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
end
