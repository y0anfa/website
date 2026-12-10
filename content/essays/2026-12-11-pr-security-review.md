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

First, the workflow runs four scanners: Semgrep for static analysis, betterleaks for secrets, osv-scanner for dependencies and zizmor for GitHub Actions workflows. Their reports are a first set of findings, and they go into the models' context.

Then, a cheap model reads the scanners' reports and the change and lists everything that might be a problem. It's fast, and it's allowed to be wrong. Its job is to not miss things. It misses less than the expensive model, at the cost of many false positives.

Last, a more expensive model checks each finding against the code and drops the ones it can show aren't exploitable. Its job is judgement. Only what survives gets posted on the pull request. On its own, it would miss more than the cheap model, which surprised me: cheap models just find things. As a judge, it doesn't need to find anything.

Three more things keep the cost down: 
1. The review starts only with the code the pull request changes, and follows function calls to find code the change might make vulnerable.
2. A push identical to an earlier one reuses its review, which happened 804 times out of 4,140. That's a 19% reduction in cost without any effort.
3. The instructions and rules are the same on every run, so we cache them.

For a median pull request, a review takes one to two minutes.

## The first version was backwards

The first version gave the whole review to the expensive model. It seemed like the safe choice: put the best model where it matters. It cost $0.19 a review.

It was the wrong place. Finding means reading everything and flagging a lot, and that's where most of the tokens go. Verifying means looking hard at a few candidates, and that's where quality matters. Paying the top price for the wide step meant paying for volume, not judgement.

In the third version, Haiku finds and Sonnet verifies. A review now costs $0.06, a third of the price. The verifier still takes 76% of the bill, but it spends it on candidates, not on every line. It drops more than half of the candidates it looks at.

## What gets posted

Not every finding becomes a comment. P1 and P2 findings are posted on the pull request, and a P1 only when the review is highly confident. P3 findings go in a summary instead.

Security keeps every finding as data, and engineers only see what's worth their time.

## The flaw it caught

Our product scans emails, either automatically or when an employee reports one, and groups them into phishing campaigns by fingerprinting them. An admin can mark a campaign as safe.

A pull request changed how we handle one kind of email. The review flagged that the change let an attacker influence the fingerprint. That could let a phishing email avoid being grouped into its campaign. Worse, it could let an attacker make an email match a campaign an admin had already marked as safe.

That's not a missing input check. It's a design flaw. It was fixed in a follow-up pull request.

## Engineers argue with it

Each finding asks for a reaction and a reply, and engineers also reach out directly when it matters. The review has posted 162 findings. Engineers answered 79 of them, and refuted 57% of those.

That number isn't a failure. It's the most useful data we have. Each refuted finding comes with a reason, usually a fact about the code the review didn't know. Since then, the review has been improved to keep those facts as precedents and stop raising the same finding twice.

Here's one. A feature helps admins write their own security-awareness courses. A research step searches the web, and the server downloads the images on the pages it finds. The review flagged it: anyone can publish a web page, so an image link could point to an internal address, like a cloud metadata service, and our server would fetch it from inside the network. That's server-side request forgery, and it was a fair question.

The author answered in the thread. Every download already goes through an outbound proxy that refuses private and internal addresses, and it treats each redirect as a new request. The code confirmed it. The review wasn't wrong about the risk. It just didn't know about the proxy. That fact is now a precedent, and the review doesn't raise it again.

## A dataset of our own mistakes

Tuning on gut feeling doesn't work, so I built a dataset. I looked for every hardening and vulnerability fix I could find across pull requests, issues and messages, then traced each one back to the pull request that introduced the flaw. I added the refuted findings and benign pull requests, so the review is also judged on what it shouldn't flag.

Each new version runs against it before it ships. The harness is judged on three numbers: how many known flaws it finds, how many false positives it raises on benign pull requests, and what a review costs. The workflow around it is judged on two more: cost per pull request, and how long it takes.

## Pragmatism is cheaper

We spent $259 in three weeks. Most of what made the review better came from engineers telling it where it was wrong, and from listening when they were right.

I want it on more repositories, so it has to stay cheap and fast as it grows. That's why cost and duration sit next to recall in the dataset, so engineers don't wait on it, and the bill stays small.

Security teams should listen to engineers and be pragmatic about risk. Engineers don't need to be told that security matters. They need it in the place where they already work, and they need it to answer back. Security is everyone's business, or there is no business.
