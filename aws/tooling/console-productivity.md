---
title: "AWS console productivity"
type: guide
status: draft
summary: "Using several accounts at once, finding resources across Regions, and avoiding wrong-account mistakes in the console."
tags: [aws, console, resource-explorer]
applies_to: ["AWS Management Console", "AWS Resource Explorer"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/awsconsolehelpdocs/latest/gsg/multisession.html
  - https://docs.aws.amazon.com/resource-explorer/latest/userguide/getting-started.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_use_switch-role-console.html
  - https://docs.aws.amazon.com/cloudshell/latest/userguide/working-with-cloudshell.html
owner: W1-06
---

# AWS console productivity

## Overview

The console is good for looking around and poor for repeating things. These features cover its two weak spots: working in more than one account, and finding a resource when you don't know its Region. If you do something twice in the console, move it to the CLI or to code.

## How it works

**Sessions.** The console keeps your sign-in in browser cookies. Without multi-session, one browser holds one identity, and signing in to a second account replaces the first in every open tab. With multi-session on, each identity gets its own subdomain, so sessions no longer share cookies:

```text
https://000000000000-aaaaaaaa.us-east-1.console.aws.amazon.com/console/home?region=us-east-1
```

**Search.** The search bar at the top finds services, features and documentation. It also finds your resources, using AWS Resource Explorer. Resource Explorer keeps an index in each Region. An *aggregator index* in one Region collects the others, and makes search work across Regions.

## Key decisions and trade-offs

| To use several accounts | Good for | Limits |
|---|---|---|
| Multi-session | Everyday work | Five sessions per browser. The setting is per browser |
| Separate browser profiles or containers | Keeping production apart, with its own color and bookmarks | More setup |
| Switch role | Accounts without Identity Center | Replaces the current session in that browser unless multi-session is on |

| Resource Explorer access | Results |
|---|---|
| Read-only policy only | Partial: tagged resources, and newer untagged ones |
| Full setup, with its service-linked role | Complete, for supported resource types |

## Common tasks

### Turn on multi-session

1. Open the account menu at the top right.
2. Choose **Turn on multi-session**.
3. To add an identity, open the same menu, choose **Add session**, then **Sign in**. You can also open another role from the Identity Center access portal.

Up to five identities can be active in one browser, in the same or different accounts. To turn it off, choose **Disable multi-session** at `https://console.aws.amazon.com/`, or clear the browser's cookies.

### Find a resource

Type in the search bar at the top, using Resource Explorer's syntax:

| Query | Finds |
|---|---|
| `i-0123456789abcdef0` | One resource by ID |
| `service:ec2 region:eu-west-1` | EC2 resources in one Region |
| `resourcetype:ec2:volume` | One type |
| `tag:Env=prod` | A tag and value |
| `tag:none` | Untagged resources |

From the CLI:

```bash
aws resource-explorer-2 search \
  --query-string 'resourcetype:ec2:volume tag:none' \
  --query 'Resources[].[Region,Arn]' --output text
```

If results come from one Region only, there's no aggregator index. Choose an aggregator Region in the Resource Explorer settings.

### Open CloudShell from where you are

Choose the CloudShell icon in the navigation bar. The shell starts in the console's current Region, as the current identity. Check both before you change anything:

```bash
aws sts get-caller-identity --query Arn --output text
echo "$AWS_REGION"
```

See [cloudshell.md](cloudshell.md).

### Share a link that works

Copy the URL with its `region=` part. If multi-session is on, your URL contains an account-specific subdomain, and it won't suit a colleague's session. In documentation, use the generic form, `https://console.aws.amazon.com/ec2/home?region=us-east-1`.

> [!WARNING]
> Unverified: the console steps and the search query syntax weren't tested, because no console access was available. The multi-session and Resource Explorer behavior comes from the pages in `sources`. Labels change often.

## Gotchas and limits

- **Old bookmarks and multi-session.** The console's address changes when multi-session is on. Bookmarks, and browser extensions that match on the address, may need an update.
- **An empty list usually means the wrong Region.** Check the Region selector first.
- **Search isn't an inventory.** Resource Explorer covers supported types only, and new resources take time to appear. For audits, use AWS Config.
- **You see only what you may see.** Results depend on the permissions of the current session.

## Security and cost notes

Five open accounts make it easier to change the wrong one. Use read-only roles by default, keep administrator sessions short, and put production in its own browser profile. Multi-session has no charge.

## Related

- [cloudshell.md](cloudshell.md)
- [cli-setup-and-profiles.md](cli-setup-and-profiles.md)
- [cli-cookbook.md](cli-cookbook.md)
- [IAM Identity Center concepts](../security-identity/identity-center/concepts.md)
