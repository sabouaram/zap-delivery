

export function getBaseUrl() {
  return (
    localStorage.getItem('zap_admin_url') ||
    import.meta.env.VITE_API_URL ||
    'http://localhost:8080'
  );
}

export function getToken() {
  return (
    localStorage.getItem('zap_admin_token') ||
    import.meta.env.VITE_API_TOKEN ||
    ''
  );
}

/** @param {string} baseUrl @param {string} token */
export function saveConfig(baseUrl, token) {
  localStorage.setItem('zap_admin_url', baseUrl);
  localStorage.setItem('zap_admin_token', token);
}
