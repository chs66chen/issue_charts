# frozen_string_literal: true

module ChartsHelper
  def predefined_types
    { t(:label_created_vs_closed_issues) => t(:value_created_vs_closed_issues) }
  end

  def standard_fields
    {
      t(:field_category)    => 'category',
      t(:field_status)      => 'status',
      t(:field_assigned_to) => 'assigned_to',
      t(:field_author)      => 'author',
      t(:field_created_on)  => 'created_on'
    }
  end

  # 多 tracker 版本（jsonb 陣列支援）
  def group_by_field_options_for_trackers(tracker_ids)
    ids = Array(tracker_ids)
    fields = standard_fields.dup
    fields.merge!(custom_field_options_for_trackers(ids))
    fields
  end

  def custom_field_options_for_trackers(tracker_ids)
    ids = Array(tracker_ids).map(&:to_s)
    return {} if ids.blank? || ids.include?('ALL')

    tracker_ids_int = ids.map(&:to_i).select(&:positive?)
    trackers = Tracker.where(id: tracker_ids_int)
    return {} if trackers.empty?

    cfs = trackers.flat_map(&:custom_fields).uniq
    cfs.sort_by(&:name).to_h do |cf|
      ["#{cf.name} [#{l(:label_custom_field)}]", "cf_#{cf.id}"]
    end
  end

  def normalize_range_type(label)
    case label
    when l(:label_day), l(:label_days), l(:label_day_plural)       then 'days'
    when l(:label_month), l(:label_months), l(:label_month_plural) then 'months'
    when l(:label_year), l(:label_years), l(:label_year_plural)    then 'years'
    else label.to_s
    end
  end

  def chart_start_date(chart)
    return 30.days.ago.to_date unless chart.range_integer.present? && chart.range_type.present?

    unit = normalize_range_type(chart.range_type)
    case unit
    when 'days'   then chart.range_integer.to_i.days.ago.to_date
    when 'months' then chart.range_integer.to_i.months.ago.to_date
    when 'years'  then chart.range_integer.to_i.years.ago.to_date
    else               30.days.ago.to_date
    end
  end

  def issue_scope(chart)
    return Issue.none unless chart.is_a?(Chart)

    scope = Issue.includes(:status, :tracker).where(project_id: chart.projects)

    if chart.tracker_ids.is_a?(Array) && chart.tracker_ids.any? && !chart.all_trackers?
      tracker_ids_int = chart.tracker_ids.map(&:to_i).select(&:positive?)
      scope = scope.where(tracker_id: tracker_ids_int) if tracker_ids_int.any?
    end

    scope = scope.where('created_on > ?', chart_start_date(chart)) if chart.range_integer.present?

    if chart.group_by_field.present?
      assoc = chart.group_by_field.to_s
      scope = scope.includes(assoc.to_sym) if Issue.reflect_on_association(assoc.to_sym)
    end

    scope
  end

  def apply_status_filter(scope, status_flag)
    case status_flag.to_s
    when 'o' then scope.joins(:status).where(issue_statuses: { is_closed: false })
    when 'c' then scope.joins(:status).where(issue_statuses: { is_closed: true })
    else scope
    end
  end

  def extract_group_key(issue, chart)
    return l(:label_none) unless chart.is_a?(Chart)

    field = chart.group_by_field.to_s

    if field.start_with?('cf_')
      cf_id = field.delete_prefix('cf_').to_i
      cf = CustomField.find_by(id: cf_id)
      return l(:label_no_custom_value) unless cf
      value = issue.custom_field_value(cf_id)
      return value.presence || l(:label_no_custom_value)
    end

    case field
    when 'created_on'  then issue.created_on&.strftime('%Y-%m-%d') || l(:label_no_date)
    when 'tracker'     then issue.tracker&.name || l(:label_tracker_all)
    when 'status'      then issue.status&.name || l(:label_no_status)
    when 'priority'    then issue.priority&.name || l(:label_no_priority)
    when 'assigned_to' then issue.assigned_to&.name || l(:label_unassigned)
    when 'author'      then issue.author&.name || l(:label_no_author)
    when 'category'    then issue.category&.name || l(:label_no_category)
    else
      if (assoc = Issue.reflect_on_association(field.to_sym))
        issue.public_send(assoc.name)&.name || l(:label_none)
      else
        issue.public_send(field) rescue l(:label_none)
      end
    end
  end

  def analyze_chart_data(chart)
    return {
      grouped: { l(:label_no_data) => [] },
      summary: { l(:label_no_data) => { count: 0, open: 0, closed: 0, estimated: 0.0, spent: 0.0 } },
      chart_data: { l(:label_no_data) => 0 },
      fallback: true
    } unless chart.is_a?(Chart)

    issues = issue_scope(chart)
    issues = apply_status_filter(issues, chart.issue_status)
    issues = issues.includes(:time_entries) if chart.time.to_s == 'spent_hours'

    grouped = Hash.new { |h, k| h[k] = [] }
    summary = {}
    chart_data = {}

    issues.find_each do |issue|
      key = extract_group_key(issue, chart)
      next if key.blank?
      grouped[key] << issue
    end

    grouped.each do |key, group|
      open   = group.count { |i| !i.status.is_closed }
      closed = group.count { |i| i.status.is_closed }
      est    = group.sum(&:estimated_hours).to_f
      spent  = group.sum { |i| i.time_entries.sum(:hours) }.to_f
      count  = group.size

      summary[key] = { count: count, open: open, closed: closed, estimated: est, spent: spent }

      chart_data[key] = case chart.time.to_s
                        when ''                then count
                        when 'estimated_hours' then est
                        when 'spent_hours'     then spent
                        else count
                        end
    end

    fallback = chart_data.blank?

    {
      grouped: grouped.presence || { l(:label_no_data) => [] },
      summary: summary.presence || { l(:label_no_data) => { count: 0, open: 0, closed: 0, estimated: 0.0, spent: 0.0 } },
      chart_data: chart_data.presence || { l(:label_no_data) => 0 },
      fallback: fallback
    }
  end

def chart_html(chart)
  return content_tag(:p, l(:label_chart_error)) unless chart.is_a?(Chart)

  type = chart.chart_type.to_s
  result = chart.predefined? ? created_vs_closed_series(chart, type) : analyze_chart_data(chart)
  raw_data = chart.predefined? ? result : result[:chart_data]
  raw_data = raw_data.presence || { l(:label_no_data) => 0 }

  color_map = generate_color_map(raw_data.keys)
  options = chart_options(chart)

  node =
    case type
    when 'bar', 'column'
      series = raw_data.map do |label, value|
        {
          name: label,
          data: { label => value },
          color: color_map[label]
        }
      end
      type == 'bar' ? bar_chart(series, **options) : column_chart(series, **options)

    when 'line', 'area'
      options[:colors] = color_map.values
      type == 'line' ? line_chart(raw_data, **options) : area_chart(raw_data, **options)

    when 'pie'
      pie_chart(raw_data, **options)

    else
      Rails.logger.warn "Unknown chart type: #{type}"
      column_chart(raw_data, **options)
    end

  return node if chart.predefined?

  safe_join([
    node,
    content_tag(:div, "#{range_label(chart)} / #{group_label(chart)}", class: 'chart-range-label'),
    render(partial: 'charts/chart_summary', locals: { chart: chart, data: result })
  ])
end

  def chart_options(chart)
    {
      height: '320px',
      library: {
        title: chart.name.presence || t(:label_untitled_chart),
        backgroundColor: '#ffffff',
        legend: { position: 'bottom' }
      }
    }
  end

  def range_label(chart)
    n = chart.range_integer.to_i
    type = chart.range_type.to_s

    key = case type
          when l(:label_day), l(:label_days), l(:label_day_plural)
            n == 1 ? :label_day : :label_days
          when l(:label_month), l(:label_months), l(:label_month_plural)
            n == 1 ? :label_month : :label_months
          when l(:label_year), l(:label_years), l(:label_year_plural)
            n == 1 ? :label_year : :label_years
          else
            :label_none
          end

    "#{n} #{l(key)}"
  end

  def group_link(chart, label, status = '*')
    label = label.to_s.presence || 'none'
    chart_issues_path(chart, label, status)
  end

  def group_label(chart)
    return l(:label_none) unless chart.is_a?(Chart)

    if chart.group_by_field.present?
      if chart.group_by_field.to_s.start_with?('cf_')
        cf_id = chart.group_by_field.to_s.delete_prefix('cf_').to_i
        cf = CustomField.find_by(id: cf_id)
        "#{l(:label_group_by)}：#{cf&.name || l(:label_no_custom_value)}"
      else
        label = l("field_#{chart.group_by_field}", default: chart.group_by_field.humanize)
        "#{l(:label_group_by)}：#{label}"
      end
    else
      l(:label_none)
    end
  end
  
def generate_color_map(labels)
  fixed_palette = %w[
    #3366CC #DC3912 #FF9900 #109618 #990099 #0099C6 #DD4477 #66AA00 #B82E2E #316395
    #994499 #22AA99 #AAAA11 #6633CC #E67300 #8B0707 #651067 #329262 #5574A6 #3B3EAC
    #FF33CC #33FF99 #FF6633 #33CCFF #CCFF33 #FFCC33 #33FFCC #FF3399 #99FF33 #3399FF
    #FF6666 #66FF66 #6666FF #FFCC99 #99CCFF #CC99FF #FF99CC #99FFCC #CCFF99 #FF9966
    #6699FF #FF6699 #99FF66 #66FF99 #9966FF #66CCFF #FF66CC #CCFF66 #FFCC66 #66FFCC
  ]

  Hash[labels.map.with_index do |label, i|
    color = if i < fixed_palette.size
      fixed_palette[i]
    else
      # 🔹 超過 50，自動產生 HSL 顏色（色環分佈）
      hue = (i * 137) % 360 # 使用黃金角度分佈
      "hsl(#{hue}, 65%, 55%)"
    end
    [label, color]
  end]
end
  
end