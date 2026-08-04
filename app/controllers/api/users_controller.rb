module Api
  class UsersController < ApplicationController
    skip_forgery_protection

    def index
      render json: Users::Store.list
    end

    def create
      data = build_validated_data(partial: false)
      return if performed?

      user = Users::Store.create(data)
      LowOps::Metrics::USERS_CREATED_TOTAL.increment
      render json: user, status: :created
    rescue StandardError => e
      render json: { detail: e.message }, status: :internal_server_error
    end

    def show
      user = Users::Store.get(params[:user_id], include_private: false)
      return render json: { detail: "Not found." }, status: :not_found unless user

      render json: user.slice(:id, :name, :email, :avatar)
    rescue StandardError => e
      render json: { detail: e.message }, status: :internal_server_error
    end

    def update
      existing = Users::Store.get(params[:user_id], include_private: true)
      return render json: { detail: "Not found." }, status: :not_found unless existing

      partial = request.patch?
      data = build_validated_data(partial: partial)
      return if performed?

      apply_avatar(data, params[:user_id], existing[:avatar_key])
      user = Users::Store.update(params[:user_id], data, partial: partial)
      return render json: { detail: "Not found." }, status: :not_found unless user

      render json: user
    rescue StandardError => e
      render json: { detail: e.message }, status: :internal_server_error
    end

    def destroy
      deleted = Users::Store.delete(params[:user_id])
      return head :not_found unless deleted

      head :no_content
    rescue StandardError => e
      render json: { detail: e.message }, status: :internal_server_error
    end

    def avatar
      user = Users::Store.get(params[:user_id], include_private: true)
      return render json: { detail: "Not found." }, status: :not_found unless user

      payload = Users::Avatars.load_payload(user)
      return render json: { detail: "Not found." }, status: :not_found unless payload

      response.set_header("Cache-Control", "private, no-cache, must-revalidate")
      send_data payload.body, type: payload.content_type, disposition: "inline"
    rescue StandardError => e
      render json: { detail: e.message }, status: :internal_server_error
    end

    private

    def build_validated_data(partial:)
      name = nil
      email = nil
      has_name = false
      has_email = false

      if request.content_mime_type&.json?
        body = request.request_parameters
        body = {} unless body.is_a?(Hash)
        if body.key?("name") || body.key?(:name)
          has_name = true
          name = (body["name"] || body[:name]).to_s
        end
        if body.key?("email") || body.key?(:email)
          has_email = true
          email = (body["email"] || body[:email]).to_s
        end
      else
        if params.key?(:name)
          has_name = true
          name = params[:name].to_s
        end
        if params.key?(:email)
          has_email = true
          email = params[:email].to_s
        end
      end

      errors = {}
      if partial
        validate_name(name, errors) if has_name
        validate_email(email, errors) if has_email
      else
        validate_name(name, errors)
        validate_email(email, errors)
      end

      if errors.any?
        render json: errors, status: :bad_request
        return
      end

      uploaded = read_avatar_file
      {
        name: name.to_s.strip,
        email: email.to_s.strip,
        set_name: has_name,
        set_email: has_email,
        set_avatar: false,
        avatar: nil,
        avatar_key: nil,
        pending_upload: uploaded
      }
    rescue StandardError
      render json: { avatar_file: [ "Invalid file." ] }, status: :bad_request
      nil
    end

    def validate_name(name, errors)
      if name.to_s.strip.empty?
        errors[:name] = [ "This field is required." ]
      elsif name.to_s.length > 150
        errors[:name] = [ "Ensure this field has no more than 150 characters." ]
      end
    end

    def validate_email(email, errors)
      if email.to_s.strip.empty?
        errors[:email] = [ "This field is required." ]
      elsif email.to_s !~ URI::MailTo::EMAIL_REGEXP
        errors[:email] = [ "Enter a valid email address." ]
      end
    end

    def read_avatar_file
      file = params[:avatar_file]
      return nil unless file.respond_to?(:read)

      {
        filename: file.original_filename,
        content_type: file.content_type,
        body: file.read
      }
    end

    def apply_avatar(data, user_id, previous_key)
      return unless data[:pending_upload]

      avatar, key = Users::Avatars.save(data[:pending_upload], user_id, previous_key)
      data[:avatar] = avatar
      data[:avatar_key] = key
      data[:set_avatar] = true
      data[:pending_upload] = nil
    end
  end
end
