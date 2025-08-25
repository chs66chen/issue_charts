require 'csv'

class ChartsController < ApplicationController
  before_action :find_project, only: [:index, :new, :create, :update_options]
  before_action :find_chart, only: %i[show edit update destroy update_edit_options issues export]
  helper :charts
  include ChartsHelper

  def index
    @chart = Chart.new(project_id: @project.id, tracker_ids: [first_tracker_id_for(@project)].compact)
    @charts = Chart.where(project_id: @project.id)
  end

  def show
    unless @chart.is_a?(Chart)
      redirect_to projects_path, alert: t(:label_chart_error)
      return
    end

    @project = @chart.project
    @can_edit_chart = User.current.allowed_to?(:edit_charts, @project)
  end

  def new
    @chart = Chart.new(project_id: @project.id, tracker_ids: [first_tracker_id_for(@project)].compact)
  end

  def create
    @chart = Chart.new(chart_params)
    @chart.project_id = @project.id
    @chart.user_id = User.current.id if User.current
    @chart.time = 'estimated_hours' if @chart.time.blank?

    if @chart.save
      redirect_to project_chart_path(@chart.project, @chart), notice: t(:notice_chart_created)
    else
      flash.now[:error] = t(:label_chart_error)
      render :new
    end
  end

  def edit
    unless @chart.is_a?(Chart)
      redirect_to projects_path, alert: t(:label_chart_error)
      return
    end

    @project = @chart.project
    @can_edit_chart = User.current.allowed_to?(:edit_charts, @project)
  end

  def update
    @chart.time = 'estimated_hours' if chart_params[:time].blank?

    if @chart.is_a?(Chart) && @chart.update(chart_params)
      redirect_to project_chart_path(@chart.project, @chart), notice: t(:notice_chart_updated)
    else
      flash.now[:error] = t(:label_chart_error)
      render :edit
    end
  end

  def destroy
    unless @chart.is_a?(Chart)
      redirect_to projects_path, alert: t(:label_chart_error)
      return
    end

    @project = @chart.project
    @chart.destroy
    redirect_to project_charts_path(@project), notice: t(:notice_chart_deleted)
  end

  def update_options
    chart_input = if params[:chart].present?
                    chart_params
                  else
                    params.permit(
                      :name, :chart_type, :group_by_field, :range_integer,
                      :range_type, :issue_status, :time, :is_public,
                      tracker_ids: []
                    )
                  end

    chart_input[:tracker_ids] ||= []

    @chart = Chart.new(chart_input)
    @chart.project_id = @project.id

    prepare_chart_options(@chart)

    form_builder = view_context.form_with(
      model: @chart,
      url: project_charts_path(@project),
      local: true
    ) { |f| f }

    render 'update_options', locals: form_builder_locals(form_builder)
  end

def update_edit_options
  unless @chart.is_a?(Chart)
    render plain: t(:label_chart_error), status: :not_found
    return
  end

  if request.patch?
    # 🔹 PATCH：提交更新
    if @chart.update(chart_params)
      redirect_to project_chart_path(@chart.project, @chart), notice: t(:notice_chart_updated)
    else
      flash.now[:error] = t(:label_chart_error)
      render :edit
    end
  else
    # 🔹 GET：載入 AJAX 表單片段
    @project = @chart.project
    @chart.assign_attributes(chart_params)
    prepare_chart_options(@chart)

    form_builder = view_context.form_with(
      model: @chart,
      url: project_chart_path(@chart.project, @chart),
      method: :patch,
      local: true
    ) { |f| f }

    render 'update_edit_options', locals: form_builder_locals(form_builder)
  end
end

  def issues
    @chart = Chart.find_by(id: params[:chart_id] || params[:id])
    return render_404 unless @chart.is_a?(Chart)

    @group  = params[:group].presence || l(:label_none)
    @status = params[:status].presence || '*'

    result = analyze_chart_data(@chart)
    grouped = result[:grouped]
    matched_key = grouped.keys.find { |k| k.to_s == @group.to_s }
    @issues = grouped[matched_key] || []

    case @status
    when 'o' then @issues.reject! { |i| i.status.is_closed }
    when 'c' then @issues.select! { |i| i.status.is_closed }
    end

    @issues.sort_by!(&:id)
  end
  
def export
  @chart = Chart.find_by(id: params[:id])
  return render_404 unless @chart

  result = analyze_chart_data(@chart)
  summary = result[:summary]

  csv = CSV.generate(headers: true) do |csv|
    csv << [
      l(:label_group_by),
      l(:label_open_issues_plural),
      l(:label_closed_issues_plural),
      l(:label_total),
      l(:label_estimated_hours),
      l(:label_spent_hours)
    ]
    summary.each do |label, stats|
      csv << [
        label,
        stats[:open],
        stats[:closed],
        stats[:count],
        stats[:estimated],
        stats[:spent]
      ]
    end
  end

  send_data "\uFEFF" + csv, filename: "chart_#{@chart.id}_summary.csv", type: 'text/csv'
end
  private

  def find_project
    @project = Project.find_by(identifier: params[:project_id]) || Project.find_by(id: params[:project_id])
    redirect_to projects_path, alert: t(:label_project_not_found) unless @project
  end

  def find_chart
    @chart = Chart.find_by(id: params[:id])
    @chart = nil unless @chart.is_a?(Chart)
  end

  def chart_params
    p = params.require(:chart).permit(
      :name, :chart_type, :group_by_field, :range_integer, :range_type,
      :issue_status, :time, :is_public, :project_id,
      tracker_ids: []
    )
	p[:is_public] = ActiveModel::Type::Boolean.new.cast(p[:is_public])
    p[:tracker_ids] ||= []
    p[:range_type] = normalize_range_type(p[:range_type]) if p[:range_type].present?
    p
  end

  def first_tracker_id_for(project)
    return nil unless project
    Tracker.joins(:projects).where(projects: { id: project.id }).distinct.first&.id
  end

  def prepare_chart_options(chart)
    @chart_type_options     = chart_type_options
    @tracker_options        = all_tracker_options_with_status(chart.project_id)
    @group_by_field_options = group_by_field_options_for_trackers(chart.tracker_ids)
    @range_type_options     = range_type_options
    @issue_status_options   = issue_status_options
    @time_options           = time_options
  end

  def all_tracker_options_with_status(project_id)
    enabled_ids = Tracker.joins(:projects).where(projects: { id: project_id }).pluck(:id)
    options = Tracker.all.map do |tracker|
      label = enabled_ids.include?(tracker.id) ? tracker.name : "#{tracker.name} (#{l(:label_disabled)})"
      [label, tracker.id.to_s]
    end
    options.unshift([l(:label_tracker_all), 'ALL'])
  end

  def form_builder_locals(form_builder)
    {
      form_builder: form_builder,
      chart_type_options: @chart_type_options,
      tracker_options: @tracker_options,
      group_by_field_options: @group_by_field_options,
      range_type_options: @range_type_options,
      issue_status_options: @issue_status_options,
      time_options: @time_options
    }
  end
  

end