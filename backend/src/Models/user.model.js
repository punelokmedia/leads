import mongoose, { Schema } from "mongoose";

const phoneVerificationSchema = new Schema(
  {
    purpose: { type: String, enum: ["LOGIN", "PHONE_CHANGE"], required: true },
    phoneNumber: { type: String, required: true },
    userId: { type: Schema.Types.ObjectId, required: true },
    provider: { type: String, enum: ["twilio", "local"], required: true },
    verificationSid: String,
    codeHash: String,
    sentAt: { type: Date, required: true },
    expiresAt: { type: Date, required: true },
  },
  { _id: false },
);

const AddressSchema = new Schema(
  {
    label: {
      type: String,
      enum: ["HOME", "OFFICE", "OTHER"],
      default: "HOME",
    },
    street: {
      type: String,
      required: true,
      trim: true,
    },
    landmark: {
      type: String,
      trim: true,
    },
    city: {
      type: String,
      required: true,
      trim: true,
    },
    state: {
      type: String,
      required: true,
      trim: true,
    },
    country: {
      type: String,
      default: "India",
    },
    zipcode: {
      type: String,
      required: true,
    },
  },
  { _id: false },
);

const UserSchema = new Schema(
  {
    firstname: {
      type: String,
      required: true,
      trim: true,
    },

    lastname: {
      type: String,
      required: true,
      trim: true,
    },

    email: {
      type: String,
      required: true,
      unique: true,
      lowercase: true,
      trim: true,
    },

    password: {
      type: String,
      default: null,
    },
    googleId: {
      type: String,
    },

    providers: {
      type: [String],
      enum: ["LOCAL", "GOOGLE"],
      default: [],
    },

    phoneNumber: { type: String, set: value => typeof value === 'string' ? value.trim() || undefined : value },
    sessionVersion: { type: Number, default: 0 },
    walletBalancePaise: { type: Number, default: 0, min: 0, max: Number.MAX_SAFE_INTEGER, validate: Number.isSafeInteger, select: false },
    walletDebtPaise: { type: Number, default: 0, min: 0, max: Number.MAX_SAFE_INTEGER, validate: Number.isSafeInteger, select: false },
    walletFrozen: { type: Boolean, default: false },
    walletFrozenReason: { type: String, select: false },
    referralCreditPaise: { type: Number, default: 0, min: 0, max: 10000, select: false },
    referralVersion: { type: Number, default: 0, select: false },
    referralCode: {
      type: String,
      immutable: true,
      default: function () {
        // The complete account ID keeps codes unique without collision retries.
        return `NL${this._id.toString().toUpperCase()}`;
      },
      match: /^NL[A-F0-9]{24}$/,
    },
    businessName: {
      type: String,
      trim: true,
      default: "",
    },
    workType: {
      type: String,
      trim: true,
      default: "",
    },
    businessType: { type: String, trim: true, maxlength: 80, default: "" },
    gstNumber: { type: String, trim: true, uppercase: true, maxlength: 15, default: "" },
    businessAddress: { type: String, trim: true, maxlength: 1000, default: "" },
    serviceArea: { type: String, trim: true, maxlength: 500, default: "" },
    serviceRadiusKm: { type: Number, enum: [10, 25, 50], default: 25 },
    additionalAreas: [{ type: String, trim: true, maxlength: 100 }],
    yearsInBusiness: { type: String, trim: true, maxlength: 80, default: "" },
    website: { type: String, trim: true, maxlength: 2048, default: "" },
    city: {
      type: String,
      trim: true,
      default: "",
    },
    profilePic: String,
    devicePermissions: {
      location: { type: String, enum: ['granted', 'denied', 'not_requested'], default: 'not_requested' },
      files: { type: String, enum: ['granted', 'denied', 'not_requested', 'limited'], default: 'not_requested' },
      updatedAt: Date,
    },
    currentLocation: {
      type: { type: String, enum: ['Point'] },
      coordinates: { type: [Number], default: undefined },
    },
    locationUpdatedAt: Date,
    profileAddress: { type: String, trim: true, default: "" },
    categories: [{ type: Schema.Types.ObjectId, ref: "Category" }],
    state: { type: String, trim: true, default: "" },

    role: {
      type: String,
      enum: ["ADMIN", "USER"],
      default: "USER",
    },
    isBlocked: {
      type: Boolean,
      default: false,
    },

    address: {
      type: AddressSchema,
      default: null,
    },

    resetOtp: String,
    resetOtpExpire: Date,
    loginOtp: String,
    loginOtpExpire: Date,
    pendingPhoneNumber: {
      type: String,
      default: "",
    },
    // Active phone OTP, bound to one purpose, phone number and user. With Twilio the
    // code never reaches this server; the dev-only local provider stores only a hash.
    phoneVerification: {
      type: phoneVerificationSchema,
      default: undefined,
    },
    registrationFeePaid: {
      type: Boolean,
      default: false,
    },
    registrationFeePaidAt: Date,
    registrationPayment: {
      razorpayOrderId: String,
      razorpayPaymentId: String,
      razorpaySignature: String,
      amount: Number,
      currency: String,
    },
  },
  { timestamps: true },
);

UserSchema.index(
  { googleId: 1 },
  {
    unique: true,
    partialFilterExpression: { googleId: { $exists: true } },
  },
);

UserSchema.index({ "address.city": 1, "address.state": 1 });
UserSchema.index(
  { referralCode: 1 },
  { unique: true, partialFilterExpression: { referralCode: { $type: "string" } } },
);
UserSchema.index(
  { phoneNumber: 1 },
  {
    unique: true,
    partialFilterExpression: { phoneNumber: { $type: "string", $gt: "" } },
  },
);

UserSchema.set("toJSON", {
  transform(_document, result) {
    for (const field of ["sessionVersion", "password", "resetOtp", "resetOtpExpire", "loginOtp", "loginOtpExpire", "pendingPhoneNumber", "phoneVerification"]) {
      delete result[field];
    }
    if (result.registrationPayment) delete result.registrationPayment.razorpaySignature;
    return result;
  },
});

export const User = mongoose.model("User", UserSchema);

const pendingPhoneSignupSchema = new Schema({
  _id: String,
  phoneVerification: { type: phoneVerificationSchema, required: true },
});
pendingPhoneSignupSchema.index({ "phoneVerification.expiresAt": 1 }, { expireAfterSeconds: 0 });
export const PendingPhoneSignup = mongoose.model("PendingPhoneSignup", pendingPhoneSignupSchema);
