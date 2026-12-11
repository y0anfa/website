---
title: What building our security review harness taught us
date: 2026-12-11
summary: An AI security review for $0.18 a pull request.
description: We dropped our code security tool and built our own review in pull requests. A cheap model finds, an expensive one verifies, and it costs $0.18 a PR.
---

In November we dropped our code security tool. We didn't buy another one.

A tool like this costs around $50k a year. Most of them aren't worth it anymore. We built our own review harness instead: the scanners, prompts and models that review a pull request. It went live in mid-November, and it now runs on four repositories.

```stats
$0.18 | per pull request
1,422 | pull requests reviewed in three weeks
$259  | spent in total
```

## A cheap model finds, an expensive one verifies

The review runs in GitHub Actions and calls the models on AWS. It has three steps.

```mermaid
flowchart TD
  P[New push on a pull request] --> Q{Identical to an<br>earlier push?}
  Q -->|yes| R[Reuse the earlier review]
  Q -->|no| S[Scanners<br>Semgrep, betterleaks, osv-scanner, zizmor]
  S --> F[Finder: Haiku<br>lists every candidate]
  F --> V[Verifier: Sonnet<br>drops what is not exploitable]
  V -->|P1 and P2| C[Comments on the pull request]
  V -->|P3| M[Pull request summary]
  V -.->|every finding| D[(Findings data)]
```

First, the workflow runs four scanners: Semgrep for static analysis, betterleaks for secrets, osv-scanner for dependencies and zizmor for GitHub Actions workflows. Their reports are a first set of findings, and they go into the models' context.

Second, a cheap model reads the change and the scanners' reports, and lists everything that might be a problem. It's fast, and it's allowed to be wrong: its job is to not miss things. It misses less than the expensive model, at the cost of many false positives.

Third, a more expensive model checks each candidate against the code and drops the ones it can show aren't exploitable. Its job is judgement. Only what survives is posted. Used on its own as the finder, it would miss more than the cheap one. That surprised me. Cheap models just find things. So the expensive model doesn't need to find anything, only to judge.

Three other choices keep the cost down:

1. The review starts from the code the pull request changes, and follows function calls to reach code the change might make vulnerable.
2. A push identical to an earlier one reuses its review. That happened 804 times out of 4,140, a 19% saving for free.
3. The instructions and rules are the same on every run, so we cache them.

A review of a median pull request takes one to two minutes.

## The first version was backwards

The first version gave the whole review to the expensive model. It seemed like the safe choice: put the best model where it matters. It cost $0.19 a review.

It was the wrong place. Finding means reading everything and flagging widely, and that's where most of the tokens go. Verifying means examining a few candidates closely, and that's where quality matters. Paying the top price for the wide step meant paying for volume, not for judgement.

In the third version, Haiku finds and Sonnet verifies. A review now costs $0.06, a third of the original price. The verifier still accounts for 76% of the bill, but it spends it on candidates rather than on every line, and it drops more than half of them.

## What gets posted

Not every finding becomes a comment. P1 and P2 findings are posted on the pull request, and a P1 only when the review is highly confident. P3 findings go in a summary.

Security keeps every finding as data, and engineers only see what's worth their time.

## A design flaw, caught before merge

Our product scans emails, either automatically or when an employee reports one, and groups them into phishing campaigns by fingerprinting them. An admin can mark a campaign as safe.

A pull request changed how we handle one kind of email. The review flagged that the change let an attacker influence the fingerprint. A phishing email could then avoid being grouped into its campaign. Worse, an attacker could make an email match a campaign an admin had already marked as safe.

That's not a missing input check. It's a design flaw. It was fixed in a follow-up pull request.

## Engineers argue with it

Each finding asks for a reaction and a reply, and engineers also reach out directly when it matters. The review has posted 162 findings. Engineers answered 79 of them and refuted 57% of those.

That number isn't a failure. It's the most useful data we have. Each refutation comes with a reason, usually a fact about the code the review didn't know. The review now keeps those facts as precedents, so it doesn't raise the same finding twice.

Here's one. A feature helps admins write their own security-awareness courses. A research step searches the web, and the server downloads the images on the pages it finds. The review flagged it: anyone can publish a web page, so an image link could point to an internal address, such as a cloud metadata service, and our server would fetch it from inside the network. That's server-side request forgery, and it was a fair question.

The author answered in the thread. Every download already goes through an outbound proxy that refuses private and internal addresses, and treats each redirect as a new request. The code confirmed it. The review was right about the risk and wrong about the exposure, because it didn't know about the proxy. That fact is now a precedent.

## A dataset of our own mistakes

Tuning on gut feeling doesn't work, so I built a dataset. I collected every hardening and vulnerability fix I could find across pull requests, issues and messages, then traced each one back to the pull request that introduced the flaw. I added refuted findings and benign pull requests, so the review is also measured on what it shouldn't flag.

Every new version runs against this dataset before it ships. The harness is measured on three numbers: how many known flaws it finds, how many false positives it raises on benign pull requests, and what a review costs. The workflow around it is measured on two more: cost per pull request, and duration.

## Pragmatism over tooling

We spent $259 in three weeks. Most of the improvements came from engineers showing the review where it was wrong, and from taking them seriously when they were right.

The next step is more repositories, so the review has to stay cheap and fast as it grows. That is why cost and duration are measured alongside recall: engineers shouldn't wait on the review, and the bill should stay small.

Security teams should listen to engineers and address risk pragmatically. Engineers don't need to be told that security matters. They need it where they already work, and they need it to answer their questions. Security is everyone's business, or there is no business.
