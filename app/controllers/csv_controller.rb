class CsvController < ApplicationController
  def new; end

  def document
    start_date, end_date = requested_period

    if start_date.blank? || end_date.blank?
      redirect_to csv_filter_path,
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

  def requested_period
    return [ Date.current - 1.day, Date.current ] if params[:period] == "last_two_days"

    [ date_from_params(:start_date), date_from_params(:end_date) ]
  end

  def date_from_params(key)
    parts = (1..3).map { |i| params["[#{key}(#{i}i)]"] }
    return if parts.any?(&:blank?)

    Date.new(*parts.map(&:to_i))
  rescue Date::Error
    nil
  end
end
