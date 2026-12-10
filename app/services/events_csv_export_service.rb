require "csv"

class EventsCsvExportService
  HEADER = %w[
    CPF NUMERO_CR VALIDADE_CR NUMERO_REGISTRO_ARMA ORGAO_EMISSOR_REGISTRO_ARMA
    NUMERO_SERIE_ARMA MARCA_FABRICANTE NUMERO_CRAF GRUPO_ARMA LIVRO_SISTEMA
    FOLHA_NUMERO DATA_HORA_LANCAMENTO DATA_HORA_PARTICIPACAO TOTAL_DISPAROS
    TIPO_EVENTO NIVEL CNPJ_ENTIDADE_EVENTO CNPJ_CLUBE CR_CLUBE VALIDADE_CR_CLUBE
  ].freeze

  ORGAO_EMISSOR = "Exército Brasileiro"
  LIVRO_SISTEMA = "Clube Member Management"
  CNPJ_CLUBE = "11371357000100"
  CNPJ_FPTE = "43879147000106"
  CNPJ_CBTE = "34098244000170"

  def initialize(start_date:, end_date:)
    @start_date = start_date
    @end_date = end_date
  end

  def call
    CSV.generate(force_quotes: true, col_sep: ",", row_sep: "\n") do |csv|
      csv << HEADER
      events.each { |event| csv << row_for(event) }
    end
  end

  private

  def events
    Event.includes(:partner, :weapon)
         .where(created_at: @start_date.in_time_zone.beginning_of_day..
                           @end_date.in_time_zone.end_of_day)
         .order(:created_at, :id)
  end

  def club
    @club ||= Partner.club
  end

  def row_for(event)
    partner = event.partner
    weapon = event.weapon

    [
      digits(partner&.cpf),
      format_cr(partner&.registry_certificate),
      format_date(partner&.registry_certificate_expiration_date),
      clean(weapon&.sigma),
      ORGAO_EMISSOR,
      clean(weapon&.serial_number),
      clean(weapon&.brand),
      clean(weapon&.sigma),
      clean(weapon&.weapon_group),
      LIVRO_SISTEMA,
      event.sheet,
      format_datetime(event.created_at),
      format_datetime(event.date),
      event.ammo_amount,
      clean(tipo_evento(event.activity)),
      clean(nivel(event)),
      clean(cnpj_entidade(event)),
      CNPJ_CLUBE,
      clean(club&.registry_certificate),
      format_date(club&.registry_certificate_expiration_date)
    ].map { |value| clean(value) }
  end

  def tipo_evento(activity)
    activity == "Treino" ? "Treinamento" : activity
  end

  def nivel(event)
    return "Municipal" if event.activity == "Treino"

    event.level if event.activity == "Competição"
  end

  def cnpj_entidade(event)
    return unless event.activity == "Competição"

    case event.level
    when "Municipal" then CNPJ_FPTE
    when "Regional" then CNPJ_CBTE
    end
  end

  # Remove não dígitos, completa com zeros à esquerda e formata 000000-00.
  # Com mais de 8 dígitos, usa os 8 últimos.
  def format_cr(value)
    digits = digits(value)
    return "" if digits.empty?

    digits = digits.rjust(8, "0")[-8, 8]
    "#{digits[0, 6]}-#{digits[6, 2]}"
  end

  def format_date(value)
    value&.strftime("%d/%m/%Y").to_s
  end

  def format_datetime(value)
    value&.in_time_zone&.strftime("%d/%m/%Y %H:%M:%S").to_s
  end

  def digits(value)
    value.to_s.gsub(/\D/, "")
  end

  # Troca apóstrofos por espaço e evita quebras de linha dentro do campo.
  def clean(value)
    value.to_s.gsub(/['’]/, " ").gsub(/[\r\n\t]+/, " ")
  end
end
