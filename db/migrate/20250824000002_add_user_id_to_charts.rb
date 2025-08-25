class AddUserIdToCharts < ActiveRecord::Migration[6.1]
  def up
    unless column_exists?(:charts, :user_id)
      add_column :charts, :user_id, :integer, comment: 'Chart owner (creator)'
    end

    unless index_exists?(:charts, :user_id)
      add_index :charts, :user_id
    end
  end

  def down
    remove_index :charts, :user_id if index_exists?(:charts, :user_id)
    remove_column :charts, :user_id if column_exists?(:charts, :user_id)
  end
end