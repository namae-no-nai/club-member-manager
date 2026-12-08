class AddWeaponGroupToWeapons < ActiveRecord::Migration[8.0]
  def change
    add_column :weapons, :weapon_group, :string
  end
end
