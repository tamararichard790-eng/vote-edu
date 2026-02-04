;; VoteEdu - Blockchain Student Voting System for School Governance
;; A comprehensive voting system for students to participate in school decisions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-registered (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-active (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-voting-not-active (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-invalid-vote (err u107))
(define-constant err-unauthorized (err u108))
(define-constant err-invalid-time (err u109))
(define-constant err-proposal-ended (err u110))
(define-constant err-already-delegated (err u111))
(define-constant err-cannot-delegate-self (err u112))
(define-constant err-invalid-status (err u113))

;; Vote choices
(define-constant vote-for u1)
(define-constant vote-against u2)
(define-constant vote-abstain u3)

;; Proposal status
(define-constant status-pending u0)
(define-constant status-active u1)
(define-constant status-passed u2)
(define-constant status-rejected u3)
(define-constant status-cancelled u4)

;; Data Variables
(define-data-var next-student-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var admin principal contract-owner)

;; Data Maps

;; Student registry
(define-map students
  principal
  {
    student-id: uint,
    name: (string-ascii 100),
    grade: uint,
    is-active: bool,
    registration-block: uint,
    total-votes-cast: uint
  }
)

;; Student ID to principal mapping
(define-map student-ids
  uint
  principal
)

;; Proposals
(define-map proposals
  uint
  {
    title: (string-utf8 200),
    description: (string-utf8 500),
    proposer: principal,
    category: (string-ascii 50),
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    votes-abstain: uint,
    status: uint,
    creation-block: uint,
    total-voters: uint
  }
)

;; Vote records - tracks if a student voted on a proposal
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    choice: uint,
    vote-block: uint,
    vote-weight: uint
  }
)

;; Delegation - students can delegate their vote to another student
(define-map delegations
  { delegator: principal, proposal-id: uint }
  {
    delegate: principal,
    delegation-block: uint
  }
)

;; Vote power - tracks accumulated voting power through delegation
(define-map vote-power
  { proposal-id: uint, voter: principal }
  uint
)

;; Admin list for multiple administrators
(define-map admins
  principal
  bool
)

;; Private Functions

;; Check if caller is admin
(define-private (is-admin (caller principal))
  (or 
    (is-eq caller (var-get admin))
    (default-to false (map-get? admins caller))
  )
)

;; Check if student is registered and active
(define-private (is-student-active (student principal))
  (match (map-get? students student)
    student-data (get is-active student-data)
    false
  )
)

;; Get current vote weight for a voter (includes delegations)
(define-private (get-vote-weight (proposal-id uint) (voter principal))
  (default-to u1 (map-get? vote-power { proposal-id: proposal-id, voter: voter }))
)

;; Check if proposal is currently active
(define-private (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (and
      (is-eq (get status proposal) status-active)
      (>= stacks-block-height (get start-block proposal))
      (<= stacks-block-height (get end-block proposal))
    )
    false
  )
)

;; Calculate proposal outcome
(define-private (calculate-outcome (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (if (> (get votes-for proposal) (get votes-against proposal))
      status-passed
      status-rejected
    )
    status-rejected
  )
)

;; Public Functions

;; Admin Functions

;; Add a new admin
(define-public (add-admin (new-admin principal))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (ok (map-set admins new-admin true))
  )
)

;; Remove an admin
(define-public (remove-admin (admin-to-remove principal))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (ok (map-delete admins admin-to-remove))
  )
)

;; Student Management Functions

;; Register a new student
(define-public (register-student (student principal) (name (string-ascii 100)) (grade uint))
  (let
    (
      (current-id (var-get next-student-id))
    )
    (asserts! (is-admin tx-sender) err-owner-only)
    (asserts! (is-none (map-get? students student)) err-already-registered)
    (map-set students student
      {
        student-id: current-id,
        name: name,
        grade: grade,
        is-active: true,
        registration-block: stacks-block-height,
        total-votes-cast: u0
      }
    )
    (map-set student-ids current-id student)
    (var-set next-student-id (+ current-id u1))
    (ok current-id)
  )
)

;; Self-registration for students (if enabled)
(define-public (self-register (name (string-ascii 100)) (grade uint))
  (let
    (
      (current-id (var-get next-student-id))
    )
    (asserts! (is-none (map-get? students tx-sender)) err-already-registered)
    (map-set students tx-sender
      {
        student-id: current-id,
        name: name,
        grade: grade,
        is-active: true,
        registration-block: stacks-block-height,
        total-votes-cast: u0
      }
    )
    (map-set student-ids current-id tx-sender)
    (var-set next-student-id (+ current-id u1))
    (ok current-id)
  )
)

;; Update student status (activate/deactivate)
(define-public (update-student-status (student principal) (is-active bool))
  (let
    (
      (student-data (unwrap! (map-get? students student) err-not-registered))
    )
    (asserts! (is-admin tx-sender) err-owner-only)
    (ok (map-set students student (merge student-data { is-active: is-active })))
  )
)

;; Proposal Management Functions

;; Create a new proposal
(define-public (create-proposal 
    (title (string-utf8 200))
    (description (string-utf8 500))
    (category (string-ascii 50))
    (start-block uint)
    (end-block uint)
  )
  (let
    (
      (proposal-id (var-get next-proposal-id))
    )
    (asserts! (is-student-active tx-sender) err-not-active)
    (asserts! (> end-block start-block) err-invalid-time)
    (asserts! (>= start-block stacks-block-height) err-invalid-time)
    (map-set proposals proposal-id
      {
        title: title,
        description: description,
        proposer: tx-sender,
        category: category,
        start-block: start-block,
        end-block: end-block,
        votes-for: u0,
        votes-against: u0,
        votes-abstain: u0,
        status: status-pending,
        creation-block: stacks-block-height,
        total-voters: u0
      }
    )
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Activate a proposal (admin only)
(define-public (activate-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    (asserts! (is-admin tx-sender) err-owner-only)
    (asserts! (is-eq (get status proposal) status-pending) err-invalid-status)
    (ok (map-set proposals proposal-id (merge proposal { status: status-active })))
  )
)

;; Cancel a proposal (admin or proposer)
(define-public (cancel-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    (asserts! 
      (or 
        (is-admin tx-sender)
        (is-eq tx-sender (get proposer proposal))
      )
      err-unauthorized
    )
    (ok (map-set proposals proposal-id (merge proposal { status: status-cancelled })))
  )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (outcome (calculate-outcome proposal-id))
    )
    (asserts! (is-eq (get status proposal) status-active) err-invalid-status)
    (asserts! (> stacks-block-height (get end-block proposal)) err-voting-not-active)
    (ok (map-set proposals proposal-id (merge proposal { status: outcome })))
  )
)

;; Voting Functions

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-choice uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (student (unwrap! (map-get? students tx-sender) err-not-registered))
      (weight (get-vote-weight proposal-id tx-sender))
    )
    (asserts! (get is-active student) err-not-active)
    (asserts! (is-proposal-active proposal-id) err-voting-not-active)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)
    (asserts! (or (is-eq vote-choice vote-for) (is-eq vote-choice vote-against) (is-eq vote-choice vote-abstain)) err-invalid-vote)
    
    ;; Record the vote
    (map-set votes { proposal-id: proposal-id, voter: tx-sender }
      {
        choice: vote-choice,
        vote-block: stacks-block-height,
        vote-weight: weight
      }
    )
    
    ;; Update proposal vote counts
    (map-set proposals proposal-id
      (merge proposal
        {
          votes-for: (if (is-eq vote-choice vote-for) (+ (get votes-for proposal) weight) (get votes-for proposal)),
          votes-against: (if (is-eq vote-choice vote-against) (+ (get votes-against proposal) weight) (get votes-against proposal)),
          votes-abstain: (if (is-eq vote-choice vote-abstain) (+ (get votes-abstain proposal) weight) (get votes-abstain proposal)),
          total-voters: (+ (get total-voters proposal) u1)
        }
      )
    )
    
    ;; Update student vote count
    (map-set students tx-sender
      (merge student { total-votes-cast: (+ (get total-votes-cast student) u1) })
    )
    
    (ok true)
  )
)

;; Delegate vote to another student
(define-public (delegate-vote (proposal-id uint) (delegate principal))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    (asserts! (is-student-active tx-sender) err-not-active)
    (asserts! (is-student-active delegate) err-not-active)
    (asserts! (not (is-eq tx-sender delegate)) err-cannot-delegate-self)
    (asserts! (is-proposal-active proposal-id) err-voting-not-active)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)
    (asserts! (is-none (map-get? delegations { delegator: tx-sender, proposal-id: proposal-id })) err-already-delegated)
    
    ;; Record delegation
    (map-set delegations { delegator: tx-sender, proposal-id: proposal-id }
      {
        delegate: delegate,
        delegation-block: stacks-block-height
      }
    )
    
    ;; Increase delegate's vote power
    (let
      (
        (current-power (get-vote-weight proposal-id delegate))
      )
      (map-set vote-power { proposal-id: proposal-id, voter: delegate } (+ current-power u1))
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get student information
(define-read-only (get-student (student principal))
  (ok (map-get? students student))
)

;; Get student by ID
(define-read-only (get-student-by-id (student-id uint))
  (match (map-get? student-ids student-id)
    student-principal (ok (map-get? students student-principal))
    (ok none)
  )
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

;; Get vote record
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get delegation information
(define-read-only (get-delegation (proposal-id uint) (delegator principal))
  (ok (map-get? delegations { delegator: delegator, proposal-id: proposal-id }))
)

;; Get vote power for a voter on a proposal
(define-read-only (get-voter-power (proposal-id uint) (voter principal))
  (ok (get-vote-weight proposal-id voter))
)

;; Check if address is admin
(define-read-only (check-is-admin (address principal))
  (ok (is-admin address))
)

;; Get total number of students
(define-read-only (get-total-students)
  (ok (- (var-get next-student-id) u1))
)

;; Get total number of proposals
(define-read-only (get-total-proposals)
  (ok (- (var-get next-proposal-id) u1))
)

;; Check if proposal voting is active
(define-read-only (check-proposal-active (proposal-id uint))
  (ok (is-proposal-active proposal-id))
)

;; Get proposal results
(define-read-only (get-proposal-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (ok {
      proposal-id: proposal-id,
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      votes-abstain: (get votes-abstain proposal),
      total-voters: (get total-voters proposal),
      status: (get status proposal)
    })
    err-proposal-not-found
  )
)

;; title: vote-edu
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

