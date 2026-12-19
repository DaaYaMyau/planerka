class CommentsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_story

  def create
    authorize! :show, @story

    @comment = Comment.new(comment_params)
    @comment.story = @story
    @comment.user = current_user
    authorize! :create, @comment

    saved = @comment.save
    if turbo_frame_request_id == helpers.dom_id(@story, :discussion)
      @story = Story.preload(comments: [ :usefulnesses, { user: :profile } ]).find(@story.id)
      return render partial: "components/organisms/feed_discussion",
                    locals: { story: @story, newest: saved, draft: (@comment unless saved) },
                    status: saved ? :ok : :unprocessable_content
    end

    if saved
      redirect_to story_path(@story, anchor: "comments"), notice: "Комментарий добавлен"
    else
      @comments = @story.comments.includes(user: :profile).order(:created_at, :id)
      render "stories/show", status: :unprocessable_content
    end
  end

  def destroy
    comment = @story.comments.find(params.expect(:id))
    authorize! :destroy, comment

    comment.destroy
    redirect_to story_path(@story, anchor: "comments"), notice: "Комментарий удалён", status: :see_other
  end

  private

  def set_story
    @story = Story.find(params.expect(:story_id))
  end

  def comment_params
    params.expect(comment: [ :body ])
  end
end
