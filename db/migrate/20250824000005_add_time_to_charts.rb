class AddTimeToCharts < ActiveRecord::Migration[6.1]
  def up
    if table_exists?(:charts)
      unless column_exists?(:charts, :time)
        add_column :charts, :time, :string, default: '', comment: 'Time calculation type (e.g. estimated_hours, spent_hours)'
      end
    else
      Rails.logger.warn "⚠️ Table 'charts' does not exist. Skipping AddTimeToCharts migration."
    end
  end

  def down
    if table_exists?(:charts)
      remove_column :charts, :time if column_exists?(:charts, :time)
    else
      Rails.logger.warn "⚠️ Table 'charts' does not exist. Nothing to rollback in AddTimeToCharts."
    end
  end
end