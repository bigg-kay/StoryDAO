;; title: StoryDAO
;; version: 1.0.0
;; summary: Collaborative storytelling governance contract
;; description: Community-driven plot voting and character decisions through
;;              narrative token mechanics and escrow-based content release

;; ========================================
;; TRAITS
;; ========================================

;; ========================================
;; TOKEN DEFINITIONS
;; ========================================

;; Narrative Token (STORY) - governance and voting power
(define-fungible-token narrative-token)

;; Story NFT - represents ownership of story chapters/content
(define-non-fungible-token story-chapter uint)

;; ========================================
;; CONSTANTS
;; ========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-INITIALIZED (err u101))
(define-constant ERR-NOT-INITIALIZED (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u105))
(define-constant ERR-VOTING-ENDED (err u106))
(define-constant ERR-VOTING-NOT-ENDED (err u107))
(define-constant ERR-ALREADY-VOTED (err u108))
(define-constant ERR-CHAPTER-NOT-FOUND (err u109))
(define-constant ERR-ESCROW-NOT-FOUND (err u110))
(define-constant ERR-ESCROW-NOT-RELEASED (err u111))
(define-constant ERR-CHARACTER-NOT-FOUND (err u112))
(define-constant ERR-INVALID-PROPOSAL-TYPE (err u113))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u114))
(define-constant ERR-ALREADY-EXECUTED (err u115))
(define-constant ERR-INVALID-CHARACTER-ID (err u116))

;; Proposal types
(define-constant PROPOSAL-TYPE-PLOT u1)
(define-constant PROPOSAL-TYPE-CHARACTER u2)
(define-constant PROPOSAL-TYPE-CONTENT-RELEASE u3)
(define-constant PROPOSAL-TYPE-GOVERNANCE u4)

;; Governance parameters
(define-constant VOTING-PERIOD u144) ;; ~24 hours in blocks (assuming 10 min blocks)
(define-constant MIN-PROPOSAL-THRESHOLD u1000000) ;; Minimum tokens to create proposal
(define-constant QUORUM-PERCENTAGE u20) ;; 20% of total supply must vote
(define-constant INITIAL-TOKEN-SUPPLY u1000000000000) ;; 1 million tokens (with 6 decimals)

;; ========================================
;; DATA VARIABLES
;; ========================================

;; Contract initialization state
(define-data-var contract-owner principal tx-sender)
(define-data-var is-initialized bool false)
(define-data-var total-supply uint u0)

;; Counters
(define-data-var proposal-counter uint u0)
(define-data-var chapter-counter uint u0)
(define-data-var character-counter uint u0)
(define-data-var escrow-counter uint u0)

;; Story metadata
(define-data-var story-title (string-utf8 256) u"")
(define-data-var story-description (string-utf8 1024) u"")

;; ========================================
;; DATA MAPS
;; ========================================

;; Proposals for plot decisions, character actions, content release
(define-map proposals
    uint
    {
        proposer: principal,
        proposal-type: uint,
        title: (string-utf8 256),
        description: (string-utf8 1024),
        created-at: uint,
        voting-ends-at: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        passed: bool,
        related-chapter-id: (optional uint),
        related-character-id: (optional uint)
    }
)

;; Track votes by user per proposal
(define-map user-votes
    { proposal-id: uint, voter: principal }
    { amount: uint, vote-for: bool }
)

;; Characters in the story
(define-map characters
    uint
    {
        name: (string-utf8 64),
        description: (string-utf8 512),
        creator: principal,
        created-at: uint,
        is-active: bool,
        fate-decided: bool
    }
)

;; Story chapters with content
(define-map chapters
    uint
    {
        title: (string-utf8 256),
        content-hash: (buff 32),
        author: principal,
        created-at: uint,
        chapter-number: uint,
        is-released: bool,
        related-proposal-id: (optional uint)
    }
)

;; Escrow for content release
(define-map escrows
    uint
    {
        creator: principal,
        chapter-id: uint,
        amount-locked: uint,
        release-block: uint,
        is-released: bool,
        required-votes: uint
    }
)

;; User token balances for staking/voting power tracking
(define-map staked-balances
    principal
    uint
)

;; Contributor rewards tracking
(define-map contributor-rewards
    principal
    uint
)

;; ========================================
;; PRIVATE FUNCTIONS
;; ========================================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Calculate voting power (includes staked tokens)
(define-private (get-voting-power (user principal))
    (+
        (ft-get-balance narrative-token user)
        (default-to u0 (map-get? staked-balances user))
    )
)

;; Check if proposal has reached quorum
(define-private (has-quorum (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let (
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (required-votes (/ (* (var-get total-supply) QUORUM-PERCENTAGE) u100))
        )
            (>= total-votes required-votes)
        )
        false
    )
)

;; ========================================
;; PUBLIC FUNCTIONS
;; ========================================

;; Initialize the contract and mint initial token supply
(define-public (initialize (title (string-utf8 256)) (description (string-utf8 1024)))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (not (var-get is-initialized)) ERR-ALREADY-INITIALIZED)

        ;; Mint initial supply to contract owner
        (try! (ft-mint? narrative-token INITIAL-TOKEN-SUPPLY tx-sender))

        ;; Set story metadata
        (var-set story-title title)
        (var-set story-description description)
        (var-set total-supply INITIAL-TOKEN-SUPPLY)
        (var-set is-initialized true)

        (ok true)
    )
)

;; Transfer narrative tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? narrative-token amount sender recipient))
        (ok true)
    )
)

;; Stake tokens for increased voting power
(define-public (stake-tokens (amount uint))
    (let (
        (current-balance (ft-get-balance narrative-token tx-sender))
        (current-staked (default-to u0 (map-get? staked-balances tx-sender)))
    )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (>= current-balance amount) ERR-INSUFFICIENT-BALANCE)

        ;; Transfer tokens to contract (lock them)
        (try! (ft-transfer? narrative-token amount tx-sender (as-contract tx-sender)))

        ;; Update staked balance
        (map-set staked-balances tx-sender (+ current-staked amount))

        (ok true)
    )
)

;; Unstake tokens
(define-public (unstake-tokens (amount uint))
    (let (
        (current-staked (default-to u0 (map-get? staked-balances tx-sender)))
    )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (>= current-staked amount) ERR-INSUFFICIENT-BALANCE)

        ;; Transfer tokens back to user
        (try! (as-contract (ft-transfer? narrative-token amount tx-sender (get-tx-sender))))

        ;; Update staked balance
        (map-set staked-balances tx-sender (- current-staked amount))

        (ok true)
    )
)

;; Helper to get tx-sender in as-contract context
(define-private (get-tx-sender)
    tx-sender
)

;; Create a new proposal (plot, character, content release, or governance)
(define-public (create-proposal
    (proposal-type uint)
    (title (string-utf8 256))
    (description (string-utf8 1024))
    (related-chapter-id (optional uint))
    (related-character-id (optional uint))
)
    (let (
        (proposer-balance (get-voting-power tx-sender))
        (new-proposal-id (+ (var-get proposal-counter) u1))
    )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (>= proposer-balance MIN-PROPOSAL-THRESHOLD) ERR-INSUFFICIENT-BALANCE)
        (asserts! (or
            (is-eq proposal-type PROPOSAL-TYPE-PLOT)
            (is-eq proposal-type PROPOSAL-TYPE-CHARACTER)
            (is-eq proposal-type PROPOSAL-TYPE-CONTENT-RELEASE)
            (is-eq proposal-type PROPOSAL-TYPE-GOVERNANCE)
        ) ERR-INVALID-PROPOSAL-TYPE)

        ;; Validate related IDs if provided
        (match related-chapter-id
            chapter-id (asserts! (<= chapter-id (var-get chapter-counter)) ERR-CHAPTER-NOT-FOUND)
            true
        )
        (match related-character-id
            char-id (asserts! (<= char-id (var-get character-counter)) ERR-CHARACTER-NOT-FOUND)
            true
        )

        ;; Create proposal
        (map-set proposals new-proposal-id {
            proposer: tx-sender,
            proposal-type: proposal-type,
            title: title,
            description: description,
            created-at: stacks-block-height,
            voting-ends-at: (+ stacks-block-height VOTING-PERIOD),
            votes-for: u0,
            votes-against: u0,
            executed: false,
            passed: false,
            related-chapter-id: related-chapter-id,
            related-character-id: related-character-id
        })

        (var-set proposal-counter new-proposal-id)

        (ok new-proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let (
        (voter-power (get-voting-power tx-sender))
    )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (> voter-power u0) ERR-INSUFFICIENT-BALANCE)

        (match (map-get? proposals proposal-id)
            proposal
            (begin
                ;; Check voting period
                (asserts! (<= stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-ENDED)

                ;; Check if already voted
                (asserts! (is-none (map-get? user-votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

                ;; Record vote
                (map-set user-votes
                    { proposal-id: proposal-id, voter: tx-sender }
                    { amount: voter-power, vote-for: vote-for }
                )

                ;; Update proposal vote counts
                (map-set proposals proposal-id
                    (merge proposal {
                        votes-for: (if vote-for (+ (get votes-for proposal) voter-power) (get votes-for proposal)),
                        votes-against: (if (not vote-for) (+ (get votes-against proposal) voter-power) (get votes-against proposal))
                    })
                )

                (ok true)
            )
            ERR-PROPOSAL-NOT-FOUND
        )
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (begin
            (asserts! (> stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-NOT-ENDED)
            (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)
            (asserts! (has-quorum proposal-id) ERR-PROPOSAL-NOT-PASSED)

            (let (
                (passed (> (get votes-for proposal) (get votes-against proposal)))
            )
                ;; Update proposal status
                (map-set proposals proposal-id
                    (merge proposal {
                        executed: true,
                        passed: passed
                    })
                )

                ;; If proposal passed, execute based on type
                (if passed
                    (begin
                        ;; Reward proposer for successful proposal
                        (map-set contributor-rewards
                            (get proposer proposal)
                            (+ (default-to u0 (map-get? contributor-rewards (get proposer proposal))) u10000)
                        )
                        (ok passed)
                    )
                    (ok passed)
                )
            )
        )
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; Create a new character
(define-public (create-character (name (string-utf8 64)) (description (string-utf8 512)))
    (let (
        (new-character-id (+ (var-get character-counter) u1))
        (creator-balance (get-voting-power tx-sender))
    )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (>= creator-balance MIN-PROPOSAL-THRESHOLD) ERR-INSUFFICIENT-BALANCE)

        (map-set characters new-character-id {
            name: name,
            description: description,
            creator: tx-sender,
            created-at: stacks-block-height,
            is-active: true,
            fate-decided: false
        })

        (var-set character-counter new-character-id)

        (ok new-character-id)
    )
)

;; Submit a new chapter (requires approval via proposal)
(define-public (submit-chapter
    (title (string-utf8 256))
    (content-hash (buff 32))
    (chapter-number uint)
)
    (let (
        (new-chapter-id (+ (var-get chapter-counter) u1))
    )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)

        ;; Create chapter entry (not released until approved)
        (map-set chapters new-chapter-id {
            title: title,
            content-hash: content-hash,
            author: tx-sender,
            created-at: stacks-block-height,
            chapter-number: chapter-number,
            is-released: false,
            related-proposal-id: none
        })

        ;; Mint chapter NFT to author
        (try! (nft-mint? story-chapter new-chapter-id tx-sender))

        (var-set chapter-counter new-chapter-id)

        (ok new-chapter-id)
    )
)

;; Create escrow for content release
(define-public (create-content-escrow (chapter-id uint) (amount uint) (release-block uint) (required-votes uint))
    (let (
        (new-escrow-id (+ (var-get escrow-counter) u1))
    )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (<= chapter-id (var-get chapter-counter)) ERR-CHAPTER-NOT-FOUND)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Lock tokens in escrow
        (try! (ft-transfer? narrative-token amount tx-sender (as-contract tx-sender)))

        ;; Create escrow record
        (map-set escrows new-escrow-id {
            creator: tx-sender,
            chapter-id: chapter-id,
            amount-locked: amount,
            release-block: release-block,
            is-released: false,
            required-votes: required-votes
        })

        (var-set escrow-counter new-escrow-id)

        (ok new-escrow-id)
    )
)

;; Release content from escrow (after conditions met)
(define-public (release-escrow (escrow-id uint))
    (match (map-get? escrows escrow-id)
        escrow
        (begin
            (asserts! (not (get is-released escrow)) ERR-ALREADY-EXECUTED)
            (asserts! (>= stacks-block-height (get release-block escrow)) ERR-ESCROW-NOT-RELEASED)

            ;; Release locked tokens back to creator
            (try! (as-contract (ft-transfer? narrative-token (get amount-locked escrow) tx-sender (get creator escrow))))

            ;; Mark escrow as released
            (map-set escrows escrow-id
                (merge escrow { is-released: true })
            )

            ;; Mark chapter as released
            (match (map-get? chapters (get chapter-id escrow))
                chapter
                (map-set chapters (get chapter-id escrow)
                    (merge chapter { is-released: true })
                )
                false
            )

            (ok true)
        )
        ERR-ESCROW-NOT-FOUND
    )
)

;; Claim contributor rewards
(define-public (claim-rewards)
    (let (
        (rewards (default-to u0 (map-get? contributor-rewards tx-sender)))
    )
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (> rewards u0) ERR-INVALID-AMOUNT)

        ;; Mint reward tokens
        (try! (ft-mint? narrative-token rewards tx-sender))

        ;; Update total supply
        (var-set total-supply (+ (var-get total-supply) rewards))

        ;; Clear rewards
        (map-set contributor-rewards tx-sender u0)

        (ok rewards)
    )
)

;; Update character fate (after governance decision)
(define-public (update-character-fate (character-id uint) (proposal-id uint))
    (begin
        (asserts! (var-get is-initialized) ERR-NOT-INITIALIZED)
        (asserts! (<= character-id (var-get character-counter)) ERR-CHARACTER-NOT-FOUND)
        (asserts! (> character-id u0) ERR-INVALID-CHARACTER-ID)

        (match (map-get? proposals proposal-id)
            proposal
            (begin
                (asserts! (get executed proposal) ERR-VOTING-NOT-ENDED)
                (asserts! (get passed proposal) ERR-PROPOSAL-NOT-PASSED)
                (asserts! (is-eq (get proposal-type proposal) PROPOSAL-TYPE-CHARACTER) ERR-INVALID-PROPOSAL-TYPE)

                (match (map-get? characters character-id)
                    character
                    (begin
                        (map-set characters character-id
                            (merge character { fate-decided: true })
                        )
                        (ok true)
                    )
                    ERR-CHARACTER-NOT-FOUND
                )
            )
            ERR-PROPOSAL-NOT-FOUND
        )
    )
)

;; ========================================
;; READ-ONLY FUNCTIONS
;; ========================================

;; Get token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance narrative-token account))
)

;; Get staked balance
(define-read-only (get-staked-balance (account principal))
    (ok (default-to u0 (map-get? staked-balances account)))
)

;; Get total voting power
(define-read-only (get-total-voting-power (account principal))
    (ok (get-voting-power account))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get user vote on proposal
(define-read-only (get-user-vote (proposal-id uint) (voter principal))
    (ok (map-get? user-votes { proposal-id: proposal-id, voter: voter }))
)

;; Get character details
(define-read-only (get-character (character-id uint))
    (ok (map-get? characters character-id))
)

;; Get chapter details
(define-read-only (get-chapter (chapter-id uint))
    (ok (map-get? chapters chapter-id))
)

;; Get escrow details
(define-read-only (get-escrow (escrow-id uint))
    (ok (map-get? escrows escrow-id))
)

;; Get story metadata
(define-read-only (get-story-info)
    (ok {
        title: (var-get story-title),
        description: (var-get story-description),
        total-supply: (var-get total-supply),
        total-proposals: (var-get proposal-counter),
        total-chapters: (var-get chapter-counter),
        total-characters: (var-get character-counter),
        is-initialized: (var-get is-initialized)
    })
)

;; Get contributor rewards
(define-read-only (get-contributor-rewards (contributor principal))
    (ok (default-to u0 (map-get? contributor-rewards contributor)))
)

;; Check if voting is active for a proposal
(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok (and
            (<= stacks-block-height (get voting-ends-at proposal))
            (not (get executed proposal))
        ))
        (ok false)
    )
)

;; Get chapter owner
(define-read-only (get-chapter-owner (chapter-id uint))
    (ok (nft-get-owner? story-chapter chapter-id))
)

;; Get token name
(define-read-only (get-name)
    (ok "StoryDAO Narrative Token")
)

;; Get token symbol
(define-read-only (get-symbol)
    (ok "STORY")
)

;; Get token decimals
(define-read-only (get-decimals)
    (ok u6)
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (var-get total-supply))
)
