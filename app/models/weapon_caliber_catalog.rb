class WeaponCaliberCatalog
  PATH = Rails.root.join("config/weapon_calibers.yml").freeze

  class << self
    def entries
      @entries ||= YAML.load_file(PATH).map(&:freeze).freeze
    end

    def find(caliber:, porte:, alma:)
      entries.find { |e| e["nome"] == caliber && e["porte"] == porte && e["alma"] == alma }
    end

    # Versão enxuta para o JS do formulário: nome, porte, alma e grupo.
    def as_json_for_form
      entries.map { |e| e.slice("nome", "porte", "alma", "grupo") }
    end
  end
end
