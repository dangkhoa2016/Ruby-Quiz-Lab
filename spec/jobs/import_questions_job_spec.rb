require 'rails_helper'

RSpec.describe ImportQuestionsJob, type: :job do
  include ActiveJob::TestHelper

  let(:admin) { User.create(email: 'admin@example.com', password: 'password', role: 'admin') } # Adjust with your actual Admin factory

  describe '#perform' do
    it 'calls the service and logs activity' do
      # Note: Depends on Admin and ActivityLog model definitions to pass cleanly
      # This is a scaffolding for the test
      allow(ImportQuestionsService).to receive(:call).and_return(
        double(success_count: 5, errors: [])
      )

      # Mock User.find if needed or use real record
      allow(User).to receive(:find).with(admin.id).and_return(admin)

      expect {
        ImportQuestionsJob.perform_now('dummy/path.csv', 'csv', admin.id)
      }.to change(ActivityLog, :count).by(1)
    end
  end
end
