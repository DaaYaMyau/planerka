class PublicProfilesController < ApplicationController
  def show
    visible_stories = Story.accessible_by(current_ability, :show)
    visible_commenters = Comment.where(story_id: visible_stories.select(:id)).select(:user_id)
    @person = Profile.includes(:profession).where(user_id: visible_commenters).find(params.expect(:id))

    published_comments = Comment.where(user_id: @person.user_id, story: Story.published)
    @useful_answers_count = published_comments.joins(:usefulnesses).distinct.count(:id)
    scores = UsefulnessRewards.scores_for(published_comments)
    @topic_scores = Tag.topic.where(id: scores.keys).to_h { |tag| [ tag.name, scores.fetch(tag.id) ] }
  end
end
