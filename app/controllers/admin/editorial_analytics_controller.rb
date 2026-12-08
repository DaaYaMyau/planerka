module Admin
  class EditorialAnalyticsController < BaseController
    def show
      @topics = EditorialAnalytics.topics
      @articles = EditorialAnalytics.articles
    end
  end
end
