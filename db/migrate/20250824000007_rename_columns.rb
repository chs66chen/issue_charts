class RenameColumns < ActiveRecord::Migration[6.1]
  def up
    if table_exists?(:charts)
      if column_exists?(:charts, :public) && !column_exists?(:charts, :is_public)
        rename_column :charts, :public, :is_public
      else
        Rails.logger.warn "⚠️ Skipping rename: either 'public' does not exist or 'is_public' already present."
      end
    else
      Rails.logger.warn "⚠️ Table 'charts' does not exist. Skipping RenameColumns migration."
    end
  end

  def down
    if table_exists?(:charts)
      if column_exists?(:charts, :is_public) && !column_exists?(:charts, :public)
        rename_column :charts, :is_public, :public
      else
        Rails.logger.warn "⚠️ Skipping rollback rename: either 'is_public' does not exist or 'public' already present."
      end
    else
      Rails.logger.warn "⚠️ Table 'charts' does not exist. Nothing to rollback in RenameColumns."
    end
  end
end