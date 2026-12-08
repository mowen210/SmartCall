<script setup>
import { store } from '@/store'
import Icon from '@/components/Icon.vue'
</script>

<template>
  <router-view />
  <div class="toast-host">
    <div v-for="t in store.toasts" :key="t.id" class="toast" :class="t.type">
      <Icon :name="t.type === 'error' ? 'alert-circle' : t.type === 'info' ? 'alert-circle' : 'check-circle'" :size="17" />
      <span>{{ t.message }}</span>
    </div>
  </div>
</template>
