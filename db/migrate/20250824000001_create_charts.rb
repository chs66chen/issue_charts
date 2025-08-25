class CreateCharts < ActiveRecord::Migration[6.1]
  def up
    # 只有在 charts 表不存在時才建立
    unless table_exists?(:charts)
      create_table :charts do |t|
        t.string  :name,       null: false, comment: 'Chart name'
        t.integer :project_id, null: false, comment: 'Project reference ID'

        # 儲存多選 tracker IDs，支援 "ALL" 特殊值，直接用 jsonb
        t.jsonb   :tracker_ids, default: [], null: false,
                 comment: 'Selected tracker IDs as JSON array, e.g. ["ALL"] or ["1","3"]'

        t.string  :chart_type,    null: false, comment: 'Chart type (line, bar, pie, etc.)'
        t.string  :group_by_field, comment: 'System field or custom field (cf_x) to group by'

        t.integer :range_integer, default: 30, comment: 'Time range length'
        t.string  :range_type,    default: 'days', comment: 'Range unit: days, months, or years'
        t.string  :issue_status,  comment: 'Filter issues by status (*, o, c)'
        t.string  :time,          comment: 'Time calculation type (estimated_hours, spent_hours)'
        t.boolean :is_public,     default: false, comment: 'Public chart flag'

        t.timestamps
      end
    end

    # 加索引（防重複）
    add_index :charts, :project_id unless index_exists?(:charts, :project_id)
    add_index :charts, :is_public  unless index_exists?(:charts, :is_public)
  end

  def down
    remove_index :charts, :is_public  if index_exists?(:charts, :is_public)
    remove_index :charts, :project_id if index_exists?(:charts, :project_id)
    drop_table :charts if table_exists?(:charts)
  end
end