<script>
  import { onMount } from "svelte";
  import { isConnected, toast } from "../lib/store.js";
  import { getBaseUrl, getToken, saveConfig } from "../lib/config.js";
  import { getStats } from "../lib/api.js";

  let baseUrl = getBaseUrl();
  let token = getToken();
  let testing = false;

  onMount(() => {
    if (localStorage.getItem("zap_admin_url") || import.meta.env.VITE_API_URL) {
      testConnection(true);
    }
  });

  async function testConnection(silent = false) {
    testing = true;
    saveConfig(baseUrl, token);
    try {
      await getStats();
      isConnected.set(true);
      if (!silent) toast("Connected!");
    } catch (e) {
      isConnected.set(false);
      if (!silent) toast(`Failed: ${e.message}`, "error");
    } finally {
      testing = false;
    }
  }
</script>

<div class="page">
  <div class="ph">
    <h1>Settings</h1>
    <p class="sub">Configure your admin dashboard connection</p>
  </div>
  <div class="card">
    <h2 class="ch2">API Connection</h2>
    <p class="cd">
      Enter your backend URL and admin bearer token. The dashboard calls <code
        >/admin/*</code
      > endpoints.
    </p>
    <div class="form">
      <label
        >Backend URL <input
          type="text"
          bind:value={baseUrl}
          placeholder="http://localhost:8080"
        /><span class="ht">No trailing slash</span></label
      >
      <label
        >Admin Token <input
          type="password"
          bind:value={token}
          placeholder="your-secret-token"
        /><span class="ht"
          >Must match <code>admin.token</code> in config.yaml</span
        ></label
      >
      <button
        class="btn-primary"
        on:click={() => testConnection(false)}
        disabled={testing}>{testing ? "Testing..." : "Test & Save"}</button
      >
    </div>
  </div>
</div>

<style>
  .page {
    padding: 28px 32px;
  }
  .ph {
    margin-bottom: 24px;
  }
  .ph h1 {
    font-size: 24px;
    font-weight: 700;
    letter-spacing: -0.5px;
  }
  .sub {
    color: var(--text3);
    font-size: 14px;
    margin-top: 4px;
  }
  .card {
    background: var(--surface);
    border: 1px solid var(--border);
    border-radius: var(--radius);
    padding: 22px;
    margin-bottom: 16px;
  }
  .ch2 {
    font-size: 16px;
    font-weight: 600;
    margin-bottom: 6px;
  }
  .cd {
    font-size: 13px;
    color: var(--text3);
    margin-bottom: 18px;
    line-height: 1.5;
  }
  .cd code,
  .ht code {
    background: var(--surface3);
    padding: 2px 6px;
    border-radius: 4px;
    font-family: var(--mono);
    font-size: 12px;
  }
  .form {
    display: flex;
    flex-direction: column;
    gap: 14px;
    max-width: 500px;
  }
  .form label {
    display: flex;
    flex-direction: column;
    gap: 5px;
    font-size: 13px;
    font-weight: 500;
    color: var(--text2);
  }
  .form input {
    padding: 10px 12px;
    background: var(--surface2);
    border: 1px solid var(--border);
    border-radius: var(--radius-sm);
    color: var(--text);
    font-size: 14px;
    transition: border-color 0.15s;
  }
  .form input:focus {
    border-color: var(--accent);
  }
  .ht {
    font-size: 11px;
    color: var(--text3);
  }
  .btn-primary {
    background: var(--accent);
    color: #fff;
    padding: 10px 18px;
    border-radius: var(--radius-sm);
    font-size: 14px;
    font-weight: 600;
    transition: opacity 0.15s;
    width: fit-content;
  }
  .btn-primary:hover {
    opacity: 0.85;
  }
  .btn-primary:disabled {
    opacity: 0.5;
    cursor: not-allowed;
  }
</style>
