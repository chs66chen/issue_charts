class AddColumnsToCharts < ActiveRecord::Migration[6.1]
  def up
    if table_exists?(:charts)
      add_column :charts, :range_integer, :integer, default: 30, comment: 'Time range length' unless column_exists?(:charts, :range_integer)
      add_column :charts, :range_type, :string, default: 'days', comment: 'Range unit: days, months, years' unless column_exists?(:charts, :range_type)
    else
      Rails.logger.warn "⚠️ Table 'charts' does not exist. Skipping AddColumnsToCharts migration."
    end
  end

  def down
    if table_exists?(:charts)
      remove_column :charts, :range_integer if column_exists?(:charts, :range_integer)
      remove_column :charts, :range_type if column_exists?(:charts, :range_type)
    else
      Rails.logger.warn "⚠️ Table 'charts' does not exist. Nothing to rollback in AddColumnsToCharts."
    end
  end
end