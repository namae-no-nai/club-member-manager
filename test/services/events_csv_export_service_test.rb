require "test_helper"
require "csv"

class EventsCsvExportServiceTest < ActiveSupport::TestCase
  HEADER = %w[
    CPF NUMERO_CR VALIDADE_CR NUMERO_REGISTRO_ARMA ORGAO_EMISSOR_REGISTRO_ARMA
    NUMERO_SERIE_ARMA MARCA_FABRICANTE NUMERO_CRAF GRUPO_ARMA LIVRO_SISTEMA
    FOLHA_NUMERO DATA_HORA_LANCAMENTO DATA_HORA_PARTICIPACAO TOTAL_DISPAROS
    TIPO_EVENTO NIVEL CNPJ_ENTIDADE_EVENTO CNPJ_CLUBE CR_CLUBE VALIDADE_CR_CLUBE
  ].freeze

  setup do
    @club = create_partner(
      name: "Clube",
      cpf: "390.533.447-05",
      cr: "66098",
      expiration: Date.new(2035, 1, 2)
    )
    @partner = create_partner(
      name: "José da Silva",
      cpf: "529.982.247-25",
      cr: "123456",
      expiration: Date.new(2034, 5, 6)
    )
    @weapon = create_weapon
  end

  test "gera o cabeçalho exato com 20 colunas e sem BOM" do
    csv = export(start_date: Date.new(2050, 1, 1), end_date: Date.new(2050, 1, 1))

    assert_equal HEADER.map { |column| "\"#{column}\"" }.join(","), csv.split("\n").first
    assert_equal 20, CSV.parse(csv, headers: true).headers.size
    refute csv.start_with?("\uFEFF")
    refute_includes csv, "\r"
  end

  test "filtra por created_at incluindo o início e o fim do dia" do
    create_event(activity: "Treino", created_at: Time.zone.local(2040, 3, 9, 23, 59, 59))
    create_event(activity: "Treino", created_at: Time.zone.local(2040, 3, 10, 0, 0, 0))
    create_event(activity: "Treino", created_at: Time.zone.local(2040, 3, 11, 23, 59, 59))
    create_event(activity: "Treino", created_at: Time.zone.local(2040, 3, 12, 0, 0, 0))

    rows = rows_for(start_date: Date.new(2040, 3, 10), end_date: Date.new(2040, 3, 11))

    assert_equal 2, rows.size
    assert_equal(
      [ "10/03/2040 00:00:00", "11/03/2040 23:59:59" ],
      rows.map { |row| row["DATA_HORA_LANCAMENTO"] }
    )
  end

  test "ordena por created_at e depois por id" do
    create_event(activity: "Treino", created_at: Time.zone.local(2040, 3, 10, 12, 0, 0))
    create_event(activity: "Competição", level: "Municipal", created_at: Time.zone.local(2040, 3, 10, 10, 0, 0))
    create_event(activity: "Outros", created_at: Time.zone.local(2040, 3, 10, 11, 0, 0))
    create_event(activity: "Treino", created_at: Time.zone.local(2040, 3, 10, 11, 0, 0))

    rows = rows_for

    assert_equal(
      [ "10:00:00", "11:00:00", "11:00:00", "12:00:00" ],
      rows.map { |row| row["DATA_HORA_LANCAMENTO"].split(" ").last }
    )
    assert_equal [ "Competição", "Outros", "Treinamento", "Treinamento" ],
                 rows.map { |row| row["TIPO_EVENTO"] }
  end

  test "formata os dados do atirador, da arma e do clube" do
    create_event(
      activity: "Treino",
      created_at: Time.zone.local(2040, 3, 10, 11, 0, 0),
      date: Time.zone.local(2040, 3, 10, 10, 30, 0)
    )

    row = rows_for.first

    assert_equal "52998224725", row["CPF"]
    assert_equal "001234-56", row["NUMERO_CR"]
    assert_equal "06/05/2034", row["VALIDADE_CR"]
    assert_equal "SIGMA-1", row["NUMERO_REGISTRO_ARMA"]
    assert_equal "Exército Brasileiro", row["ORGAO_EMISSOR_REGISTRO_ARMA"]
    assert_equal "SERIE-1", row["NUMERO_SERIE_ARMA"]
    assert_equal "Taurus", row["MARCA_FABRICANTE"]
    assert_equal "SIGMA-1", row["NUMERO_CRAF"]
    assert_equal "ACRR", row["GRUPO_ARMA"]
    assert_equal "Clube Member Management", row["LIVRO_SISTEMA"]
    assert_equal "1", row["FOLHA_NUMERO"]
    assert_equal "10/03/2040 11:00:00", row["DATA_HORA_LANCAMENTO"]
    assert_equal "10/03/2040 10:30:00", row["DATA_HORA_PARTICIPACAO"]
    assert_equal "10", row["TOTAL_DISPAROS"]
    assert_equal "Treinamento", row["TIPO_EVENTO"]
    assert_equal "Municipal", row["NIVEL"]
    assert_equal "", row["CNPJ_ENTIDADE_EVENTO"]
    assert_equal "11371357000100", row["CNPJ_CLUBE"]
    assert_equal "66098", row["CR_CLUBE"]
    assert_equal "02/01/2035", row["VALIDADE_CR_CLUBE"]
    assert_equal 20, row.size
  end

  test "preserva atividade customizada em TIPO_EVENTO" do
    create_event(activity: "Tiro recreativo", created_at: Time.zone.local(2040, 3, 10, 11, 0, 0))

    row = rows_for.first

    assert_equal "Tiro recreativo", row["TIPO_EVENTO"]
    assert_equal "", row["NIVEL"]
    assert_equal "", row["CNPJ_ENTIDADE_EVENTO"]
  end

  test "preenche nível e CNPJ da entidade conforme a competição" do
    create_event(activity: "Competição", level: "Municipal", created_at: Time.zone.local(2040, 3, 10, 10, 0, 0))
    create_event(activity: "Competição", level: "Regional", created_at: Time.zone.local(2040, 3, 10, 11, 0, 0))

    rows = rows_for
    municipal = rows.find { |row| row["NIVEL"] == "Municipal" }
    regional = rows.find { |row| row["NIVEL"] == "Regional" }

    assert_equal "Competição", municipal["TIPO_EVENTO"]
    assert_equal "43879147000106", municipal["CNPJ_ENTIDADE_EVENTO"]
    assert_equal "34098244000170", regional["CNPJ_ENTIDADE_EVENTO"]
  end

  test "competição antiga sem nível sai com nível e CNPJ vazios" do
    event = create_event(activity: "Competição", level: "Municipal", created_at: Time.zone.local(2040, 3, 10, 11, 0, 0))
    event.update_column(:level, nil)

    row = rows_for.first

    assert_equal "Competição", row["TIPO_EVENTO"]
    assert_equal "", row["NIVEL"]
    assert_equal "", row["CNPJ_ENTIDADE_EVENTO"]
  end

  test "troca apóstrofos por espaço" do
    weapon = create_weapon(brand: "D'Ávila", serial_number: "SER'IE")
    create_event(activity: "Treino", weapon: weapon, created_at: Time.zone.local(2040, 3, 10, 11, 0, 0))

    row = rows_for.first

    assert_equal "D Ávila", row["MARCA_FABRICANTE"]
    assert_equal "SER IE", row["NUMERO_SERIE_ARMA"]
  end

  test "exporta campos vazios quando o atirador e o clube não têm dados" do
    partner = create_partner(name: "Sem CR", cpf: "111.444.777-35")
    weapon = create_weapon(partner: partner)
    @club.destroy

    create_event(activity: "Treino", partner: partner, weapon: weapon, created_at: Time.zone.local(2040, 3, 10, 11, 0, 0))

    row = rows_for.first

    assert_equal "11144477735", row["CPF"]
    assert_equal "", row["NUMERO_CR"]
    assert_equal "", row["VALIDADE_CR"]
    assert_equal "", row["CR_CLUBE"]
    assert_equal "", row["VALIDADE_CR_CLUBE"]
  end

  private

  def export(start_date: Date.new(2040, 3, 10), end_date: Date.new(2040, 3, 11))
    EventsCsvExportService.new(start_date: start_date, end_date: end_date).call
  end

  def rows_for(start_date: Date.new(2040, 3, 10), end_date: Date.new(2040, 3, 11))
    CSV.parse(export(start_date: start_date, end_date: end_date), headers: true)
  end

  def create_partner(name:, cpf:, cr: nil, expiration: nil)
    Partner.create!(
      full_name: name,
      cpf: cpf,
      registry_certificate: cr,
      registry_certificate_expiration_date: expiration,
      address: "Rua das Flores, 10",
      filiation_number: "98765",
      first_filiation_date: Date.new(2020, 1, 15)
    )
  end

  def create_weapon(partner: @partner, brand: "Taurus", serial_number: "SERIE-1", sigma: "SIGMA-1")
    Weapon.create!(
      partner: partner,
      sigma: sigma,
      serial_number: serial_number,
      weapon_type: "pistola",
      brand: brand,
      caliber: ".380",
      model: "T4",
      action: "semi-automático",
      bore_type: "raiada",
      authorized_use: "permitido",
      weapon_group: "ACRR"
    )
  end

  def create_event(activity:, created_at:, date: created_at, level: nil, partner: @partner, weapon: @weapon)
    Event.create!(
      partner: partner,
      weapon: weapon,
      activity: activity,
      level: level,
      date: date,
      ammo_amount: 10,
      created_at: created_at
    )
  end
end
