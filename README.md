# Azure AI Foundry chatbot

A small local chatbot backed by an Azure AI Foundry `gpt-5-mini` deployment, with three ways to set up Azure: the portal (step-by-step guide with screenshots), the Azure CLI, or Terraform.

```
.
â”œâ”€â”€ Azure-AI-Foundry-chatbot-deployment-guide.pdf   end-to-end guide with screenshots (41 pages)
â”œâ”€â”€ chatbot/
â”‚   â”œâ”€â”€ app.py          local server (Python standard library only): serves the page, calls Azure
â”‚   â””â”€â”€ index.html      chat page
â”œâ”€â”€ terraform/          creates Foundry resource + project + model deployment, writes chatbot/.env
â”œâ”€â”€ .github/workflows/terraform.yml   CI: fmt/validate/plan on changes; plan/apply/destroy by hand
â”œâ”€â”€ screenshots/        the portal screenshots used in the guide
â”œâ”€â”€ test-10-requests.ps1  sends 10 test requests to the configured deployment
â””â”€â”€ .env.example        template for chatbot/.env
```

## Quick start

1. Set up Azure, either:
   - **Portal:** follow the PDF guide, Steps 1 to 4, or
   - **Terraform:** see [terraform/README.md](terraform/README.md) (`terraform apply` writes `chatbot/.env` for you).
2. If you used the portal, copy `.env.example` to `chatbot/.env` and fill in the endpoint and key.
3. Run the chatbot:

   ```powershell
   python chatbot\app.py
   ```

4. Open http://localhost:8000.

## Notes

- Tested on 27 Dec 2026 in Real Hands-On Labs Azure sandboxes. Sandbox names, IDs and accounts in the screenshots are temporary and no longer exist.
- Capacity 1 allows 1 request per minute; space messages about a minute apart.
- `chatbot/.env` and Terraform state contain the API key and are git-ignored. Never commit them.
