class UsefulnessRewards
  PAPERCLIPS_PER_MARK = 5
  REPUTATION_PER_MARK = 12

  def self.grant(mark)
    author_id = mark.usefulable.user_id
    journal = PaperclipTransaction.where(user_id: author_id)
    journal.find_or_create_by!(source_key: "usefulness:#{mark.id}:grant") do |entry|
      entry.amount = PAPERCLIPS_PER_MARK
      entry.reason = "comment_usefulness"
    end
    recalculate_reputation(author_id)
  end

  def self.reverse(mark)
    author_id = mark.usefulable.user_id
    journal = PaperclipTransaction.where(user_id: author_id)
    grant = journal.find_by(source_key: "usefulness:#{mark.id}:grant")
    if grant
      journal.find_or_create_by!(source_key: "usefulness:#{mark.id}:reversal") do |entry|
        entry.amount = -grant.amount
        entry.reason = "comment_usefulness_reversal"
      end
    end
    recalculate_reputation(author_id)
  end

  def self.recalculate_for_stories(story_ids)
    Comment.joins(:usefulnesses).where(story_id: story_ids).distinct.pluck(:user_id).each do |author_id|
      recalculate_reputation(author_id)
    end
  end

  def self.scores_for(comments)
    marks_by_story = comments.joins(:usefulnesses).group(:story_id).count
    story_topics = StoryTag.joins(:tag).merge(Tag.topic).where(story_id: marks_by_story.keys)
                          .distinct.order(:tag_id).pluck(:story_id, :tag_id).group_by(&:first)

    scores = Hash.new(0)
    story_topics.each do |story_id, topics|
      points, remainder = REPUTATION_PER_MARK.divmod(topics.size)
      topics.each_with_index do |(_, tag_id), index|
        share = points + (index < remainder ? 1 : 0)
        scores[tag_id] += share * marks_by_story.fetch(story_id) if share.positive?
      end
    end
    scores
  end

  def self.recalculate_reputation(author_id)
    scores = scores_for(Comment.where(user_id: author_id))
    reputations = TopicReputation.where(user_id: author_id)
    reputations.where.not(tag_id: scores.keys).destroy_all
    scores.each do |tag_id, score|
      reputation = reputations.find_or_initialize_by(tag_id: tag_id)
      reputation.update!(score: score) if reputation.new_record? || reputation.score != score
    end
  end

  private_class_method :recalculate_reputation
end
