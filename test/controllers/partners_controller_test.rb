require "test_helper"

class PartnersControllerTest < ActionDispatch::IntegrationTest
  MODERN_BROWSER = { "User-Agent" => "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36" }.freeze

  test "create redirects to a safe local return path" do
    assert_difference "Partner.count", 1 do
      post partners_path, params: {
        partner: { full_name: "Novo Sócio", cpf: CPF.generate },
        return_to: "/events"
      }, headers: MODERN_BROWSER
    end

    assert_redirected_to "/events"
  end

  test "create falls back to the partner page for unsafe return paths" do
    [ "https://evil.example", "evil.example", "//evil.example" ].each do |return_to|
      assert_difference "Partner.count", 1 do
        post partners_path, params: {
          partner: { full_name: "Novo Sócio", cpf: CPF.generate },
          return_to: return_to
        }, headers: MODERN_BROWSER
      end

      assert_redirected_to partner_path(Partner.last)
    end
  end
end
