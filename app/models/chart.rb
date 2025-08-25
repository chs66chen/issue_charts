class Chart < ApplicationRecord
  belongs_to :project
  belongs_to :user, optional: true

  validates :name, :chart_type, :range_integer, presence: true
  validates :group_by_field, presence: true, unless: :predefined?
  validate :validate_tracker_selection

  STEPS = %w[chart_type chart_options].freeze
  PREDEFINED_TYPES = ['Created vs Closed Issues'].freeze

  attr_accessor :current_step

  # ------- Multi-step 表單控制 -------
  def current_step
    @current_step ||= STEPS.first
  end

  def next_step
    idx = STEPS.index(current_step)
    self.current_step = STEPS[idx + 1] if idx && idx < STEPS.size - 1
  end

  def last_step?
    current_step == STEPS.last
  end

  # ------- 型態判斷 -------
  def predefined?
    PREDEFINED_TYPES.include?(chart_type.to_s)
  end

  def not_predefined?
    !predefined?
  end

  # ------- Project 範圍計算 -------
  def projects
    return [project_id] unless Setting.display_subprojects_issues? && project.present?
    [project_id, *project.self_and_descendants.pluck(:id)].uniq
  end

  # ------- 自定義方法 -------
  def tracker_ids
    super || []   # nil → []
  end

  def tracker_ids=(value)
    super(value.presence || [])
  end

  def all_trackers?
    tracker_ids.include?('ALL')
  end

  def selected_trackers
    return Tracker.all if all_trackers?
    Tracker.where(id: tracker_ids.map(&:to_i))
  end
  

  private

  def validate_tracker_selection
    errors.add(:tracker_ids, :blank) if tracker_ids.blank?
  end
end