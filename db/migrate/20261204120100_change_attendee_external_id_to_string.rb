class ChangeAttendeeExternalIdToString < ActiveRecord::Migration[8.1]
  def up
    change_column :attendees, :external_id, :string, using: "external_id::text"
  end

  def down
    change_column :attendees, :external_id, :bigint, using: "external_id::bigint"
  end
end
