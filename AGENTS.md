# ExactaPrep — Agent Instructions

## Project context

ExactaPrep is a comprehensive digital cookbook and meal prep companion being developed as part of an AWS ECS DevOps portfolio project.

Refer to PLAN.md for the approved architecture, requirements and implementation phases. Refer to the supplied design references for visual guidance.

## Development rules

- Follow the approved implementation plan.
- Implement one development phase at a time.
- Explain proposed changes before implementing each phase.
- Obtain my approval before proceeding to the next phase.
- Keep the code readable, maintainable and appropriately structured.
- Avoid unnecessary dependencies and architectural complexity.
- Do not introduce new technologies without explaining the justification and obtaining approval.
- Maintain the single-container, stateless application architecture unless explicitly instructed otherwise.

## Design requirements

- Follow the approved Emerald Dark colour palette.
- Maintain consistent ExactaPrep branding.
- Use the supplied mockups as primary design guidance.
- Ensure responsive desktop and mobile layouts.
- Prioritise usability and accessibility.

## Testing and validation

- Write automated tests for core application functionality.
- Validate changes against the acceptance criteria in PLAN.md.
- Report test results accurately.
- Never claim that a test passed unless it was executed successfully.
- Explain how I can independently reproduce the tests.
- Preserve the required /health endpoint.

## Security

- Never hardcode credentials or secrets.
- Validate user inputs on the backend.
- Do not introduce unnecessary permissions.
- Do not fabricate recipe photograph licensing or provenance information.

## Ownership boundaries

The project owner is responsible for implementing:

- Docker and containerisation.
- Amazon ECR.
- AWS ECS ClickOps.
- Terraform infrastructure.
- GitHub Actions CI/CD.
- AWS networking, IAM, ACM and Route 53 configuration.

Do not implement these components without explicit permission.

## Version control

- Keep changes focused on the approved development phase.
- Do not commit, push or modify Git history without approval.
- Summarise modified files and their purpose after each phase.

## Learning objectives

The project owner is learning AI-assisted development alongside DevOps engineering. Explain significant technical decisions in beginner-friendly language and highlight opportunities for independent testing and review.
