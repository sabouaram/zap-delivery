<script>
  import Sidebar from './components/Sidebar.svelte';
  import Toast from './components/Toast.svelte';
  import Dashboard from './pages/Dashboard.svelte';
  import Restaurants from './pages/Restaurants.svelte';
  import Orders from './pages/Orders.svelte';
  import Settings from './pages/Settings.svelte';
  import { currentPage } from './lib/store.js';
</script>
<div class="app">
  <Sidebar />
  <main class="main">
    {#if $currentPage === 'dashboard'}<Dashboard />
    {:else if $currentPage === 'restaurants'}<Restaurants />
    {:else if $currentPage === 'orders'}<Orders />
    {:else if $currentPage === 'settings'}<Settings />
    {/if}
  </main>
  <Toast />
</div>
<style>
  .app{display:flex;min-height:100vh}
  .main{flex:1;margin-left:240px;min-height:100vh}
</style>
