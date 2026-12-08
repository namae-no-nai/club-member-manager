module ApplicationHelper
  # Só aceita caminhos locais ("/algo"); qualquer outra coisa (javascript:, URL absoluta, "//host") cai no fallback.
  def safe_return_path(value, fallback)
    return fallback unless value.is_a?(String) && value.start_with?("/")
    return fallback if value.start_with?("//", "/\\") || value.match?(/[[:cntrl:]]/)

    value
  end
end
