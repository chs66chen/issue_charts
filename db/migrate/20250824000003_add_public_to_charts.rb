class AddPublicToCharts < ActiveRecord::Migration[6.1]
  def up
    return unless table_exists?(:charts)
    unless column_exists?(:charts, :is_public)
      add_column :charts, :is_public, :boolean, default: false, null: false, comment: 'Public chart flag'
    end

    add_index :charts, :is_public unless index_exists?(:charts, :is_public)
  end

  def down
    if table_exists?(:charts)
      remove_index :charts, :is_public if index_exists?(:charts, :is_public)
      remove_column :charts, :is_public if column_exists?(:charts, :is_public)
    end
  end
end