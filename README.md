# Fortunet

## Overview

**Fortunet** is a decentralized lottery platform designed to ensure transparent, tamper-proof, and fair draws. It enables users to create lotteries, buy tickets, automatically determine winners through on-chain randomness, and manage refunds securely without any intermediaries. The contract supports multiple lotteries, flexible configurations, and safeguards against unauthorized actions or manipulations.

## Key Features

* **Lottery Creation:** Users can create new lotteries with custom ticket prices, maximum ticket limits, and specified durations.
* **Ticket Purchases:** Participants can buy multiple tickets while adhering to fair participation limits.
* **Automated Draws:** Winners are selected algorithmically using a pseudo-random formula based on block data.
* **Prize Distribution:** The prize pool is transferred directly to the winner’s wallet upon draw completion.
* **Refund Mechanism:** If a lottery ends without a draw, participants can claim refunds for purchased tickets.
* **Transparency:** All operations are publicly verifiable through read-only query functions.
* **Administrative Controls:** The designated admin can manage platform-level permissions and reassign administrative rights.

## Core Contract Components

### 1. Constants

Defines standardized error codes, operational limits, and state identifiers:

* **Error Codes:** Handle invalid states such as insufficient funds, invalid parameters, or unauthorized access.
* **Status Constants:**

  * `LOTTERY-ACTIVE` – Lottery is ongoing and tickets are available.
  * `LOTTERY-ENDED` – Lottery has been manually ended or expired.
  * `LOTTERY-DRAWN` – Winner has been determined and payout completed.
* **System Limits:**

  * `MAX-TICKETS-PER-USER` – Restricts total tickets per user.
  * `MIN-DURATION` and `MAX-DURATION` – Define valid time ranges for lottery duration.

### 2. Data Variables

* **`lottery-counter`** – Tracks the number of lotteries created.
* **`admin`** – Stores the principal address authorized to perform administrative updates.

### 3. Data Maps

* **`lotteries`** – Stores core information for each lottery including ticket price, end block, status, and prize pool.
* **`tickets`** – Records ownership and purchase details of every ticket sold.
* **`user-tickets`** – Maps users to their ticket counts and numbers within each lottery.
* **`lottery-participants`** – Maintains lists of unique participant addresses per lottery.

## Functional Components

### Lottery Management

* **`create-lottery`** – Initializes a new lottery with defined parameters (ticket price, maximum tickets, and duration).
* **`end-lottery`** – Allows the creator to close a lottery before its natural expiry.
* **`draw-winner`** – Determines and rewards the winning participant once the lottery ends and sufficient tickets are sold.

### Ticket Operations

* **`buy-tickets`** – Enables participants to purchase multiple tickets within defined limits and updates all mappings accordingly.
* **`generate-ticket-numbers`** – Produces sequential ticket identifiers for newly purchased entries.
* **`process-tickets`** – Saves ticket ownership records and timestamps of purchase.

### Refund and Prize Handling

* **`claim-refund`** – Allows users to retrieve funds from a cancelled or ended lottery without a declared winner.
* **Prize Distribution:** Automatically transfers the full prize pool to the randomly chosen winner after validation.

### Read-Only Functions

* **`get-lottery`** – Returns full details of a lottery.
* **`get-ticket`** – Fetches specific ticket ownership details.
* **`get-user-tickets`** – Lists a user’s ticket count and numbers.
* **`get-lottery-count`** – Displays the total number of lotteries created.
* **`is-lottery-active`** – Checks if a lottery is still ongoing.
* **`can-draw-winner`** – Determines if conditions for drawing a winner have been met.
* **`get-lottery-stats`** – Provides key metrics such as tickets sold, remaining time, and total prize pool.
* **`get-admin`** – Retrieves the admin address.

### Administrative Controls

* **`set-admin`** – Allows the current admin to assign a new admin principal securely.

## Validation and Security

* **Authorization Checks:** Ensures only lottery creators or admins can perform restricted actions.
* **Input Validation:** Verifies ticket counts, price thresholds, and duration constraints before processing.
* **Transaction Safety:** Uses structured error handling (`asserts!`, `try!`, and `unwrap!`) to prevent unintended state changes.
* **Prize Protection:** Validates the prize pool and winner data before distributing rewards.
* **Refund Assurance:** Guarantees ticket refunds under proper cancellation conditions.

## Workflow Summary

1. **Lottery Creation:** A user deploys a new lottery with defined ticket price, capacity, and duration.
2. **Ticket Purchase:** Participants buy tickets while the lottery is active.
3. **Lottery Conclusion:** After the end block or manual closure, the creator can trigger a draw.
4. **Winner Selection:** The system computes a pseudo-random number to select a winning ticket.
5. **Payout:** The prize pool is automatically transferred to the winner’s address.
6. **Refund Handling:** Participants can claim refunds if no winner is declared.

## Summary

**Fortunet** provides a decentralized, transparent, and verifiable lottery experience that eliminates the need for intermediaries. By enforcing strict validation, secure prize distribution, and on-chain randomness, it ensures fairness, integrity, and trust for all participants on the Stacks blockchain.
