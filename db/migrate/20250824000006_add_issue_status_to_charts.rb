class AddIssueStatusToCharts < ActiveRecord::Migration[6.1]
  def up
    if table_exists?(:charts)
      unless column_exists?(:charts, :issue_status)
        add_column :charts, :issue_status, :string, default: 'o', comment: 'Filter issues by status (*, o, c)'
      end
    else
      Rails.logger.warn "⚠️ Table 'charts' does not exist. Skipping AddIssueStatusToCharts migration."
    end
  end

  def down
    if table_exists?(:charts)
      remove_column :charts, :issue_status if column_exists?(:charts, :issue_status)
    else
      Rails.logger.warn "⚠️ Table 'charts' does not exist. Nothing to rollback in AddIssueStatusToCharts."
    end
  end
end