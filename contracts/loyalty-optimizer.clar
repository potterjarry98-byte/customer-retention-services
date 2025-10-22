;; Customer Retention Services Contract
;; Loyalty platform with churn prediction, win-back campaigns, and lifetime value optimization

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-score (err u102))

(define-map customer-profiles
  { customer: principal }
  {
    churn-risk: uint,
    engagement-level: uint,
    lifetime-value: uint,
    last-interaction: uint,
    retention-tier: (string-ascii 20)
  }
)

(define-map win-back-campaigns
  { campaign-id: uint }
  {
    target-customer: principal,
    campaign-type: (string-ascii 64),
    incentive-value: uint,
    launched-at: uint,
    status: (string-ascii 20),
    response-rate: uint
  }
)

(define-map engagement-activities
  { activity-id: uint }
  {
    customer: principal,
    activity-type: (string-ascii 64),
    value-generated: uint,
    recorded-at: uint
  }
)

(define-data-var campaign-nonce uint u0)
(define-data-var activity-nonce uint u0)

(define-read-only (get-customer-profile (customer principal))
  (ok (map-get? customer-profiles { customer: customer }))
)

(define-read-only (get-campaign (campaign-id uint))
  (ok (map-get? win-back-campaigns { campaign-id: campaign-id }))
)

(define-read-only (get-activity (activity-id uint))
  (ok (map-get? engagement-activities { activity-id: activity-id }))
)

(define-public (update-customer-profile
  (customer principal)
  (churn-risk uint)
  (engagement-level uint)
  (lifetime-value uint)
  (retention-tier (string-ascii 20)))
  (begin
    (asserts! (<= churn-risk u100) err-invalid-score)
    (asserts! (<= engagement-level u100) err-invalid-score)
    (map-set customer-profiles
      { customer: customer }
      {
        churn-risk: churn-risk,
        engagement-level: engagement-level,
        lifetime-value: lifetime-value,
        last-interaction: burn-block-height,
        retention-tier: retention-tier
      }
    )
    (ok true)
  )
)

(define-public (launch-win-back-campaign
  (target-customer principal)
  (campaign-type (string-ascii 64))
  (incentive-value uint))
  (let
    (
      (campaign-id (+ (var-get campaign-nonce) u1))
    )
    (asserts! (is-some (map-get? customer-profiles { customer: target-customer })) err-not-found)
    (map-set win-back-campaigns
      { campaign-id: campaign-id }
      {
        target-customer: target-customer,
        campaign-type: campaign-type,
        incentive-value: incentive-value,
        launched-at: burn-block-height,
        status: "active",
        response-rate: u0
      }
    )
    (var-set campaign-nonce campaign-id)
    (ok campaign-id)
  )
)

(define-public (record-engagement
  (customer principal)
  (activity-type (string-ascii 64))
  (value-generated uint))
  (let
    (
      (activity-id (+ (var-get activity-nonce) u1))
    )
    (map-set engagement-activities
      { activity-id: activity-id }
      {
        customer: customer,
        activity-type: activity-type,
        value-generated: value-generated,
        recorded-at: burn-block-height
      }
    )
    (var-set activity-nonce activity-id)
    (ok activity-id)
  )
)

(define-public (update-campaign-response
  (campaign-id uint)
  (response-rate uint))
  (let
    (
      (campaign (unwrap! (map-get? win-back-campaigns { campaign-id: campaign-id }) err-not-found))
    )
    (asserts! (<= response-rate u100) err-invalid-score)
    (map-set win-back-campaigns
      { campaign-id: campaign-id }
      (merge campaign { response-rate: response-rate })
    )
    (ok true)
  )
)

