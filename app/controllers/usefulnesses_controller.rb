class UsefulnessesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_material

  def create
    authorize! :create, Usefulness
    mark = current_user.usefulnesses.find_or_create_by(usefulable: @material)

    if mark.persisted? || mark.errors.of_kind?(:user_id, :taken)
      return render_feed_mark if feed_mark?

      redirect_to @material_path, notice: "Отмечено как полезное", status: :see_other
    else
      redirect_to @material_path, alert: mark.errors.full_messages.to_sentence, status: :see_other
    end
  end

  def destroy
    mark = current_user.usefulnesses.find_by(usefulable: @material)
    if mark
      authorize! :destroy, mark
      mark.destroy!
    end

    return render_feed_mark if feed_mark?

    redirect_to @material_path, notice: "Отметка «Полезно» снята", status: :see_other
  end

  private

  def feed_mark?
    @material.is_a?(Comment) && turbo_frame_request_id == helpers.dom_id(@material, :usefulness)
  end

  def render_feed_mark
    render partial: "components/molecules/feed_usefulness", locals: { comment: @material }
  end

  def set_material
    if params[:story_id]
      story = Story.find(params.expect(:story_id))
      authorize! :show, story
      @material = story.comments.find(params.expect(:comment_id))
      @material_path = story_path(story, anchor: "comments")
    else
      @material = Article.find_by!(slug: params.expect(:article_id))
      authorize! :read, @material
      @material_path = article_path(@material)
    end
  end
end
