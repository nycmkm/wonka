class AddProviderToEvents < ActiveRecord::Migration[8.1]
  def change
    add_column :events, :provider, :string, null: false, default: "tito"
    change_column_default :events, :provider, from: "tito", to: nil

    remove_index :events, :external_event_id, unique: true
    add_index :events, %i[provider external_event_id], unique: true
  end
end
