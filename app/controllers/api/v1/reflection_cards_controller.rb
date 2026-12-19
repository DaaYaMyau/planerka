module Api
  module V1
    class ReflectionCardsController < ApplicationController
      def index
        stories = reflection_stories
        render json: {
          site: { stories_url: stories_url, articles_url: articles_url },
          guides: Article.order(:title, :id).limit(24).map do |article|
            { slug: article.slug, title: article.title, url: article_url(article) }
          end,
          cards: stories.map { |story| card_for(story) }
        }
      end

      private

      def reflection_stories
        scope = Story.published.includes(:article, :tags, :votes)
        requested = params[:ids]
        return scope.order(created_at: :desc, id: :desc).limit(12) if requested.nil?
        return [] unless requested.is_a?(String) && requested.match?(/\A[1-9][0-9]{0,17}(?:,[1-9][0-9]{0,17}){0,11}\z/)

        ids = requested.split(",").map(&:to_i).uniq
        stories = scope.where(id: ids).index_by(&:id)
        ids.filter_map { |id| stories[id] }
      end

      def teaser_gate
        render json: { error: "reflection_cards_unavailable" }, status: :not_found
      end

      def card_for(story)
        {
          id: story.id,
          title: story.title,
          excerpt: helpers.truncate(helpers.strip_tags(story.body.to_s).squish, length: 240, separator: " "),
          story_url: story_url(story),
          comments_url: story_url(story, anchor: "comments"),
          article_url: story.article && article_url(story.article),
          article_title: story.article&.title,
          topics: story.tags.select(&:topic?).map { |tag| { id: tag.id, name: tag.name } },
          community: { total: story.votes.size, percentages: story.vote_stats, counts: story.votes.map(&:verdict).tally }
        }
      end
    end
  end
end
