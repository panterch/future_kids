# frozen_string_literal: true

class User < ApplicationRecord
  # two_factor_authenticatable includes database_authenticatable. Its login
  # strategy refuses a password without a code, so no login can skip the second
  # step (Users::OtpController)
  devise :two_factor_authenticatable,
         :recoverable, :rememberable, :trackable, :timeoutable, :lockable, :validatable, :pwned_password
  include TwoFactor

  has_one_attached :photo
  validates :photo, content_type: %i[jpg png gif], size: { less_than: 15.megabytes }

  # uploads are often named after the person ("firstname_lastname.jpg"), and
  # the name ends up in the photo's URLs, so logs and error tracking would
  # carry it: every photo is stored as "photo.<ext>" (existing ones renamed
  # by RenamePhotoAndLogoFiles). The extension comes from the content type
  # detected in the file, not from the name: "Jane.Doe" would otherwise keep
  # ".doe". Other types are rejected by the validation anyway.
  IMAGE_EXTENSIONS = { 'image/jpeg' => '.jpg', 'image/pjpeg' => '.jpg', 'image/png' => '.png',
                       'image/gif' => '.gif' }.freeze

  def photo=(attachable)
    super
    photo.blob.filename = "photo#{IMAGE_EXTENSIONS[photo.blob.content_type]}" if photo.attached?
  end

  default_scope -> { order(:name, :prename) }
  scope :active, -> { where(inactive: false) }

  before_validation :nilify_blank_password
  before_save :track_inactive

  validates :name, :prename, presence: true

  has_many :relation_logs, -> { order(created_at: :desc) }, dependent: :nullify, inverse_of: :user

  def display_name
    [name, prename].compact_blank.join(', ')
  end

  enum :exit_kind, { exit: 'exit', later: 'later', continue_term: 'continue_term', continue: 'continue' },
       validate: { allow_nil: true }
  enum :sex, { male: 'm', female: 'f', diverse: 'd' }

  human_text_attributes :absence, :available, :note, :todo
  human_rails_enum_attributes :exit_kind, :sex

  # drop the upload's EXIF/XMP/IPTC metadata from served variants: phone
  # photos carry GPS coordinates, capture time and device serial numbers,
  # none of which an avatar needs. Keep only the color profile so wide-gamut
  # (e.g. iPhone Display P3) photos don't look washed out; libvips < 8.15
  # can't keep it selectively and strips everything.
  PHOTO_SAVER = Vips.at_least_libvips?(8, 15) ? { keep: 'icc' }.freeze : { strip: true }.freeze

  # whole, uncropped photo for profile pages: ~2x the widest the col-md-4
  # column gets, so it stays sharp on HiDPI screens without shipping the
  # original upload (which can be several MB)
  def photo_medium
    photo.variant(resize_to_limit: [800, 800], saver: PHOTO_SAVER)
  end

  # small square crop for avatars in tables/lists (as opposed to
  # photo_medium's fit-within-bounds, used on profile pages). 2x the 72px
  # an .avatar-sm zooms to on hover
  def photo_thumb
    photo.variant(resize_to_fill: [144, 144], saver: PHOTO_SAVER)
  end

  protected

  def nilify_blank_password
    return unless password.blank? && password_confirmation.blank?

    self.password = self.password_confirmation = nil
  end

  def track_inactive
    return unless inactive_changed?

    self.inactive_at = (Time.zone.now if inactive?)
  end
end
