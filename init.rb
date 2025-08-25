Redmine::Plugin.register :issue_charts do
  name 'Issue Charts plugin'
  author 'Sam'
  description 'Custom issue charting plugin with multi-language support and interactive drill-down'
  version '1.0.0'
  url 'http://your-plugin-url.example.com'
  author_url 'http://your-profile-url.example.com'

  project_module :charts do
    permission :view_charts, charts: %i[index show issues]
    permission :create_charts, charts: %i[new create destroy update_options]
    permission :edit_charts, charts: %i[edit update update_edit_options]
  end

  menu :project_menu,
       :charts,
       { controller: 'charts', action: 'index' },
       caption: :label_charts,
       after: :issues,
       param: :project_id
end