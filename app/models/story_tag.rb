class StoryTag < ApplicationRecord
  belongs_to :story
  belongs_to :tag

  after_save :refresh_topic_reputation, if: -> { saved_change_to_story_id? || saved_change_to_tag_id? }
  after_destroy :refresh_topic_reputation

  private

  def refresh_topic_reputation
    story_ids = destroyed? ? [ story_id ] : [ story_id, story_id_before_last_save ].compact.uniq
    UsefulnessRewards.recalculate_for_stories(story_ids)
  end
end
