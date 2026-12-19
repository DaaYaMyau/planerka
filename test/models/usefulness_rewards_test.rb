require "test_helper"

class UsefulnessRewardsTest < ActiveSupport::TestCase
  setup do
    @comment = comments(:boris_on_published)
    @story = @comment.story
    @author = @comment.user
    @voter = users(:anna)
    @salary = tags(:salary)
  end

  test "отмена и повторная отметка восстанавливают вклад один раз" do
    mark = @voter.usefulnesses.create!(usefulable: @comment)
    other_mark = users(:vera).usefulnesses.create!(usefulable: @comment)
    assert_equal 10, balance
    assert_equal({ @salary.id => 24 }, scores)

    mark.destroy!
    assert_equal 5, balance
    assert_equal({ @salary.id => 12 }, scores)

    mark = @voter.usefulnesses.create!(usefulable: @comment)
    assert_equal 10, balance
    assert_equal({ @salary.id => 24 }, scores)

    other_mark.destroy!
    mark.destroy!
    assert_equal 0, balance
    assert_empty scores
    assert_equal [ 5, 5, -5, 5, -5, -5 ], @author.paperclip_transactions.order(:id).pluck(:amount)
  end

  test "изменение тем перераспределяет баллы без новых операций со скрепками" do
    @voter.usefulnesses.create!(usefulable: @comment)
    new_topics = 4.times.map { |i| Tag.create!(name: "Тема #{i}", kind: :topic) }
    topic_ids = ([ @salary ] + new_topics).map(&:id).sort
    @story.update!(tag_ids: topic_ids.reverse + [ tags(:trial).id ])

    assert_equal topic_ids.zip([ 3, 3, 2, 2, 2 ]).to_h, scores
    assert_equal 5, balance

    @story.update!(tag_ids: [ tags(:trial).id ])
    assert_empty scores
    assert_equal [ 5 ], @author.paperclip_transactions.pluck(:amount)
  end

  test "при удалении темы, истории или комментария вклад пересчитывается" do
    topic = Tag.create!(name: "Новая тема", kind: :topic)
    @story.tags << topic
    @voter.usefulnesses.create!(usefulable: @comment)
    second = stories(:anonymous).comments.create!(user: @author, body: "Комментарий в другой истории")
    second.story.tags << @salary
    @voter.usefulnesses.create!(usefulable: second)
    assert_equal({ @salary.id => 18, topic.id => 6 }, scores)

    topic.destroy!
    assert_equal({ @salary.id => 24 }, scores)
    assert_equal 10, balance

    @comment.destroy!
    assert_equal({ @salary.id => 12 }, scores)
    assert_equal 5, balance

    second.story.destroy!
    assert_empty scores
    assert_equal 0, balance
  end

  test "переход тега в тематический добавляет репутацию за существующие отметки" do
    @story.update!(tag_ids: [ tags(:trial).id ])
    @voter.usefulnesses.create!(usefulable: @comment)
    assert_empty scores
    assert_equal 5, balance

    tags(:trial).update!(kind: :topic)
    assert_equal({ tags(:trial).id => 12 }, scores)
    assert_equal [ 5 ], @author.paperclip_transactions.pluck(:amount)
  end

  test "откат транзакции отменяет отметку, запись журнала и пересчёт" do
    Usefulness.transaction(requires_new: true) do
      @voter.usefulnesses.create!(usefulable: @comment)
      assert_equal 5, balance
      assert_equal({ @salary.id => 12 }, scores)
      raise ActiveRecord::Rollback
    end

    assert_empty @comment.usefulnesses
    assert_empty @author.paperclip_transactions
    assert_empty scores
  end

  private

  def balance
    @author.paperclip_transactions.sum(:amount)
  end

  def scores
    @author.topic_reputations.pluck(:tag_id, :score).to_h
  end
end
