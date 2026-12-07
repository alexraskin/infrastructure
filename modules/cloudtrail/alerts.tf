locals {
  alerts = {
    activity = {
      pattern = {
        detail = { errorCode = [{ exists = false }] }
        "$or" = [
          { "detail-type" = ["AWS Console Sign In via CloudTrail"] },
          { "detail-type" = ["AWS API Call via CloudTrail"], detail = { userIdentity = { type = ["Root"] } } },
          { "detail-type" = ["AWS API Call via CloudTrail"], source = ["aws.iam"] },
          {
            "detail-type" = ["AWS API Call via CloudTrail"]
            source        = ["aws.cloudtrail"]
            detail        = { eventName = ["StopLogging", "DeleteTrail", "UpdateTrail", "PutEventSelectors"] }
          },
        ]
      }
      title = "CloudTrail activity"
      color = 16096779 # amber
    }
    denied = {
      pattern = {
        "detail-type" = ["AWS API Call via CloudTrail"]
        detail        = { errorCode = [{ prefix = "AccessDenied" }] }
      }
      title = "CloudTrail access denied"
      color = 15680580 # red
    }
  }
}

resource "aws_cloudwatch_event_rule" "alerts" {
  for_each = local.alerts
  name     = "${var.name}-${each.key}"

  event_pattern = jsonencode(each.value.pattern)
}

resource "aws_cloudwatch_event_connection" "discord" {
  name               = "${var.name}-discord"
  authorization_type = "API_KEY"

  auth_parameters {
    api_key {
      key   = "x-unused"
      value = "unused"
    }
  }
}

resource "aws_cloudwatch_event_api_destination" "discord" {
  name                             = "${var.name}-discord"
  connection_arn                   = aws_cloudwatch_event_connection.discord.arn
  invocation_endpoint              = var.discord_webhook_url
  http_method                      = "POST"
  invocation_rate_limit_per_second = 1
}

data "aws_iam_policy_document" "events_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }
  }
}

data "aws_iam_policy_document" "events_invoke" {
  statement {
    actions   = ["events:InvokeApiDestination"]
    resources = ["${aws_cloudwatch_event_api_destination.discord.arn}*"]
  }
}

resource "aws_iam_role" "alerts" {
  name               = "${var.name}-alerts"
  assume_role_policy = data.aws_iam_policy_document.events_assume.json
}

resource "aws_iam_role_policy" "alerts" {
  name   = "invoke-discord"
  role   = aws_iam_role.alerts.id
  policy = data.aws_iam_policy_document.events_invoke.json
}

resource "aws_cloudwatch_event_target" "discord" {
  for_each = aws_cloudwatch_event_rule.alerts
  rule     = each.value.name
  arn      = aws_cloudwatch_event_api_destination.discord.arn
  role_arn = aws_iam_role.alerts.arn

  input_transformer {
    input_paths = merge(
      {
        event   = "$.detail.eventName"
        service = "$.detail.eventSource"
        who     = "$.detail.userIdentity.arn"
        ip      = "$.detail.sourceIPAddress"
        region  = "$.region"
        account = "$.account"
        time    = "$.time"
      },
      each.key == "denied" ? { err = "$.detail.errorCode" } : {},
    )
    # Hand-written: jsonencode would escape the <placeholder> brackets.
    input_template = <<-EOT
      {
        "embeds": [{
          "author": {"name": "${local.alerts[each.key].title}"},
          "title": "<event>",
          "description": "`<who>`",
          "color": ${local.alerts[each.key].color},
          "fields": [
            %{if each.key == "denied"}{"name": "Error", "value": "`<err>`", "inline": false},%{endif}
            {"name": "Service", "value": "<service>", "inline": true},
            {"name": "Account", "value": "<account>", "inline": true},
            {"name": "Region", "value": "<region>", "inline": true},
            {"name": "Source IP", "value": "<ip>", "inline": true}
          ],
          "timestamp": "<time>"
        }]
      }
    EOT
  }
}
