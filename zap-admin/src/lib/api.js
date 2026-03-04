import { getBaseUrl, getToken } from './config.js';

async function parseResponse(res) {
  const text = await res.text();
  if (!text) {
    if (!res.ok) throw new Error(`HTTP ${res.status} (empty response)`);
    return {};
  }
  let data;
  try { data = JSON.parse(text); }
  catch { throw new Error(`Server returned non-JSON (HTTP ${res.status}): ${text.slice(0, 120)}`); }
  if (!res.ok) throw new Error(data.error || `HTTP ${res.status}`);
  return data;
}

async function jsonReq(method, path, body = null) {
  const opts = {
    method,
    headers: {
      'Authorization': `Bearer ${getToken()}`,
      'Content-Type': 'application/json',
    },
  };
  if (body) opts.body = JSON.stringify(body);
  let res;
  try { res = await fetch(`${getBaseUrl()}/admin${path}`, opts); }
  catch (e) { throw new Error(`Network error: ${e.message}`); }
  return parseResponse(res);
}

async function formReq(method, path, fields, file = null) {
  const fd = new FormData();
  for (const [k, v] of Object.entries(fields)) {
    if (v !== null && v !== undefined && v !== '') fd.append(k, String(v));
  }
  if (file) fd.append('file', file);
  let res;
  try {
    res = await fetch(`${getBaseUrl()}/admin${path}`, {
      method,
      headers: { 'Authorization': `Bearer ${getToken()}` },
      body: fd,
    });
  } catch (e) { throw new Error(`Network error: ${e.message}`); }
  return parseResponse(res);
}

export const getRestaurants = () => jsonReq('GET', '/restaurants');
export const getRestaurantMenu = (id) => jsonReq('GET', `/restaurants/${id}/menu`);
export const createRestaurant = (fields, file) => formReq('POST', '/restaurants', fields, file);
export const updateRestaurant = (id, fields, file) => formReq('PUT', `/restaurants/${id}`, fields, file);
export const deleteRestaurant = (id) => jsonReq('DELETE', `/restaurants/${id}`);

export const createCategory = (restId, data) => jsonReq('POST', `/restaurants/${restId}/categories`, data);
export const deleteCategory = (id) => jsonReq('DELETE', `/categories/${id}`);

export const createItem = (catId, fields, file) => formReq('POST', `/categories/${catId}/items`, fields, file);
export const updateItem = (id, fields, file) => formReq('PUT', `/items/${id}`, fields, file);
export const deleteItem = (id) => jsonReq('DELETE', `/items/${id}`);

export const getOrders = () => jsonReq('GET', '/orders');
export const getOrder = (id) => jsonReq('GET', `/orders/${id}`);
export const updateOrderStatus = (id, status) => jsonReq('PUT', `/orders/${id}/status`, { status });

export const getStats = () => jsonReq('GET', '/stats');
