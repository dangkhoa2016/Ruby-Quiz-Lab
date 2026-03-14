class ActivityLog < ApplicationRecord
  belongs_to :user, optional: true
  belongs_to :admin, class_name: 'User', optional: true
  
  serialize :metadata, coder: JSON
  
  validates :event_type, presence: true
end
