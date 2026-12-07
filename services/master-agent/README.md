# Master Agent
The brain. Consumes raw detection events and applies site context:
zone rules, shift rules, zone restrictions, event correlation and severity
scoring (rules/events tables). Decides: alert / suppressed / correlated.
In: detection events. Out: enriched events + alert triggers.
