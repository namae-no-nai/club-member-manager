class CsvController < ApplicationController
  def document
    start_date = date_from_params(:start_date)
    end_date = date_from_params(:end_date)

    if start_date.blank? || end_date.blank?
      redirect_to filter_events_path(annex: "csv"),
                  alert: "Informe a data inicial e a data final."
      return
    end

    csv = EventsCsvExportService.new(start_date:, end_date:).call

    send_data csv,
      filename: "habitualidade_#{start_date.iso8601}_#{end_date.iso8601}.csv",
      type: "text/csv; charset=utf-8",
      disposition: "attachment"
  end

  private

  def date_from_params(key)
    parts = (1..3).map { |i| params["[#{key}(#{i}i)]"] }
    return if parts.any?(&:blank?)

    Date.new(*parts.map(&:to_i))
  rescue Date::Error
    nil
  end
end
