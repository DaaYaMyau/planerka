class HomeController < ApplicationController
  def index
    return render :splash unless media_service_available?

    @filtered = Story::FILTERS.any? { |filter| params[filter].present? }
    @stories = Story.filtered(params)
  end
end
