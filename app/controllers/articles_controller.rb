class ArticlesController < ApplicationController
  load_and_authorize_resource find_by: :slug
  after_action :record_view, only: :show

  # GET /articles or /articles.json
  def index
    @articles = Article.search(params[:q]).order(:title)
  end

  # GET /articles/1 or /articles/1.json
  def show
    @stories = @article.stories.published.order(created_at: :desc)
  end

  # GET /articles/new
  def new
    @article = Article.new
  end

  # GET /articles/1/edit
  def edit
  end

  # POST /articles or /articles.json
  def create
    @article = Article.new(article_params)

    respond_to do |format|
      if @article.save
        format.html { redirect_to @article, notice: "Статья создана" }
        format.json { render :show, status: :created, location: @article }
      else
        format.html { render :new, status: :unprocessable_content }
        format.json { render json: @article.errors, status: :unprocessable_content }
      end
    end
  end

  # PATCH/PUT /articles/1 or /articles/1.json
  def update
    respond_to do |format|
      if @article.update(article_update_params)
        format.html { redirect_to @article, notice: "Статья сохранена", status: :see_other }
        format.json { render :show, status: :ok, location: @article }
      else
        format.html { render :edit, status: :unprocessable_content }
        format.json { render json: @article.errors, status: :unprocessable_content }
      end
    end
  end

  # DELETE /articles/1 or /articles/1.json
  def destroy
    @article.destroy!

    respond_to do |format|
      format.html { redirect_to articles_path, notice: "Статья удалена", status: :see_other }
      format.json { head :no_content }
    end
  end

  private
    def record_view
      return unless request.get? && request.format.html? && response.status == 200
      return if [ request.headers["Sec-Purpose"], request.headers["X-Sec-Purpose"] ].compact.any? { |purpose| purpose.include?("prefetch") }

      Article.update_counters(@article.id, views_count: 1)
    end

    # Only allow a list of trusted parameters through.
    def article_params
      attributes = params.expect(article: [ :title, :slug, :summary, :body, tag_ids: [] ])
      attributes[:tag_ids] = Tag.topic.where(id: attributes[:tag_ids]).ids if attributes.key?(:tag_ids)
      attributes
    end

    def article_update_params
      attributes = article_params
      if attributes.key?(:tag_ids)
        attributes[:tag_ids] += @article.tags.reject(&:topic?).map(&:id)
      end
      attributes
    end
end
