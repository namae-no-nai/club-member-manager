class RecordsController < ApplicationController
  def last_records
    @tab = params[:tab].presence || "socios"

    case @tab
    when "armas"
      @partner_id = params[:partner_id]
      @weapons = fetch_filtered_weapons
    when "habitualidades"
      @events = fetch_filtered_events
      @partner_id = params[:partner_id]
    else
      @partners = fetch_filtered_partners
    end
  end

  def last_events_records
    @events = fetch_filtered_events
    @partner_id = params[:partner_id]
    render layout: false
  end

  def last_weapons_records
    @weapons = fetch_filtered_weapons
    @partner_id = params[:partner_id]
    render layout: false
  end

  def last_partner_records
    @partners = fetch_filtered_partners
    render layout: false
  end

  private

  def fetch_filtered_partners
    if params[:search].present?
      search_term = "%#{params[:search].downcase}%"
      return Partner.where("LOWER(partners.full_name) LIKE ?", search_term)
           .order(created_at: :desc)
           .page(params[:page]).per(10)
    end
    Partner.order(created_at: :desc).page(params[:page]).per(10)
  end

  def fetch_filtered_events
    if params[:search].present?
      search_term = "%#{params[:search].downcase}%"
      Event.joins(:partner)
           .where("LOWER(partners.full_name) LIKE ?", search_term)
           .order(created_at: :desc)
           .page(params[:page]).per(10)
    elsif params[:partner_id].present?
      Event.where(partner_id: params[:partner_id])
           .order(created_at: :desc)
           .page(params[:page]).per(10)
    else
      Event.order(created_at: :desc)
           .page(params[:page]).per(10)
    end
  end

  def fetch_filtered_weapons
    scope = if params[:partner_id].present?
      Weapon.where(partner_id: params[:partner_id])
    else
      Weapon.all
    end

    if params[:search].present?
      search_term = "%#{params[:search].downcase}%"
      scope = scope.left_joins(:partner)
                   .where(
                     "LOWER(weapons.brand) LIKE :term OR " \
                     "LOWER(weapons.serial_number) LIKE :term OR " \
                     "LOWER(partners.full_name) LIKE :term",
                     term: search_term
                   )
    end

    scope.order(created_at: :desc).page(params[:page]).per(10)
  end
end
