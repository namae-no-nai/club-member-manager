require "test_helper"

class CsvControllerTest < ActionDispatch::IntegrationTest
  MODERN_BROWSER = { "User-Agent" => "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36" }.freeze

  HEADER_LINE = EventsCsvExportService::HEADER.map { |column| "\"#{column}\"" }.join(",")

  setup do
    @partner = Partner.create!(
      full_name: "José da Silva Santos",
      cpf: "529.982.247-25",
      registry_certificate: "123456",
      registry_certificate_expiration_date: Date.new(2034, 5, 6),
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

    Event.create!(
      partner: @partner,
      weapon: @weapon,
      activity: "Treino",
      date: Time.zone.local(2040, 3, 10, 10, 30),
      ammo_amount: 10,
      created_at: Time.zone.local(2040, 3, 10, 11, 0)
    )
  end

  test "renderiza o formulário de geração de CSV" do
    get csv_filter_path, headers: MODERN_BROWSER

    assert_response :success
    assert_select "form[action=?]", csv_generate_path
    assert_select "select[name='[start_date(1i)]']"
    assert_select "select[name='[end_date(1i)]']"
    assert_select "input[type=submit][value=?]", "Gerar CSV"
    assert_select "input[type=submit][value=?][data-disable-with]", "Gerar CSV", false
    assert_select "input[type=submit][value=?][disabled]", "Gerar CSV", false
    assert_select "button[type=submit][name=period][value=last_two_days]", text: "Gerar CSV dos últimos 2 dias"
    assert_select "a[href=?]", root_path
  end

  test "baixa o csv do período informado" do
    get "/csv/generate", params: date_params(2040, 3, 10, 2040, 3, 11), headers: MODERN_BROWSER

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_includes response.headers["Content-Disposition"], "attachment"
    assert_includes response.headers["Content-Disposition"], "habitualidade_2040-03-10_2040-03-11.csv"
    assert response.body.start_with?(HEADER_LINE)
    refute response.body.start_with?("\uFEFF")
  end

  test "baixa o csv de hoje e ontem" do
    travel_to Time.zone.local(2040, 3, 11, 12, 0) do
      get "/csv/generate", params: { period: "last_two_days" }, headers: MODERN_BROWSER
    end

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_includes response.headers["Content-Disposition"], "attachment"
    assert_includes response.headers["Content-Disposition"], "habitualidade_2040-03-10_2040-03-11.csv"
    assert_includes response.body, "SIGMA-1"
  end

  test "redireciona para o filtro quando faltam as datas" do
    get "/csv/generate", params: { annex: "csv" }, headers: MODERN_BROWSER

    assert_redirected_to csv_filter_path
    assert_equal "Informe a data inicial e a data final.", flash[:alert]
  end

  test "redireciona para o filtro quando a data é inválida" do
    get "/csv/generate", params: date_params(2040, 13, 1, 2040, 3, 11), headers: MODERN_BROWSER

    assert_redirected_to csv_filter_path
    assert_equal "Informe a data inicial e a data final.", flash[:alert]
  end

  private

  def date_params(start_year, start_month, start_day, end_year, end_month, end_day)
    {
      "[start_date(1i)]" => start_year.to_s,
      "[start_date(2i)]" => start_month.to_s,
      "[start_date(3i)]" => start_day.to_s,
      "[end_date(1i)]" => end_year.to_s,
      "[end_date(2i)]" => end_month.to_s,
      "[end_date(3i)]" => end_day.to_s
    }
  end
end
