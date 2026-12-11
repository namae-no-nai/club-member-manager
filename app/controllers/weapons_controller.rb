class WeaponsController < ApplicationController
  def index
    @partner = Partner.find_by(id: params[:partner_id])
    @weapons = Weapon.available(@partner)
    respond_to do |format|
      format.json { render json: @weapons.map(&:to_h) }
    end
  end

  def new
    @weapon = Weapon.new
    @partners = Partner.all
  end

  def create
    custom_action
    @weapon = Weapon.new(weapon_params)

    if @weapon.save
      # Respond to Turbo or AJAX
      respond_to do |format|
        format.html do
          flash[:notice] = "Registros criados com sucesso."
          redirect_to helpers.safe_return_path(params.dig(:weapon, :return_to), root_path), notice: "Arma criada com sucesso."
        end
        format.json { render json: @weapon, status: :created }
      end
    else
      @partners = Partner.all
      respond_to do |format|
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: { errors: @weapon.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def edit
    @weapon = Weapon.find params[:id]
    if @weapon.weapon_group.blank?
      @weapon.weapon_group = @weapon.suggested_weapon_group
      if @weapon.weapon_group.present?
        @weapon.authorized_use = Weapon.authorized_use_for_group(@weapon.weapon_group)
      end
    end
    @group_autofilled = @weapon.weapon_group_changed?
    @partners = Partner.all
  end

  def update
    custom_action
    @weapon = Weapon.find params[:id]
    if @weapon.update(weapon_params)
      flash[:notice] = "Registro atualizado com sucesso."
      redirect_path = params[:partner_id].present? ? partner_path(params[:partner_id]) : root_path
      redirect_to redirect_path
    else
      @partners = Partner.all
      render :edit
    end
  end

  def archive
    @weapon = Weapon.find params[:id]
    @weapon.update(archive_params)

    if params[:partner_id].present?
      redirect_to partner_path(params[:partner_id]), notice: "Arma atualizada com sucesso."
    else
      redirect_to last_records_path(tab: "armas"), notice: "Arma atualizada com sucesso."
    end
  end

  private

  def archive_params
    if @weapon.archived_at?
      return { archived_at: nil,
        archived_reason: params.dig(:weapons, :archived_reason)
      }
    end

    {
      archived_at: Time.current,
      archived_reason: params.dig(:weapons, :archived_reason)
    }
  end

  def weapon_params
    params.require(:weapon).permit(
      :partner_id, :sigma, :serial_number, :weapon_type, :brand, :caliber,
      :model, :action, :bore_type, :authorized_use, :weapon_group,
      :archived_at, :archived_reason
    )
  end

  def custom_action
    if params[:weapon][:action] == "outros"
      params[:weapon][:action] = params[:custom_action]
    end
  end
end
