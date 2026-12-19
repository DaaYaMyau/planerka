module Admin
  class EditorialAnalyticsController < BaseController
    def show
      @needs_answers = params[:topic_sort] == "needs_answers"
      @topics = EditorialAnalytics.topics(needs_answers: @needs_answers)
      @articles = EditorialAnalytics.articles
    end
  end
end
