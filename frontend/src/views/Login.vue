<script setup>
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Icon from '@/components/Icon.vue'
import { login, store, toggleTheme, toast } from '@/store'

const router = useRouter()
const route = useRoute()

const tenant = ref(localStorage.getItem('smartcall-remember') || '000000')
const username = ref('')
const password = ref('')
const remember = ref(false)
const verified = ref(false)
const showPwd = ref(false)
const loading = ref(false)
const mode = ref('account')

onMounted(() => {
  if (store.token) router.replace('/analytics')
})

function verify() {
  if (verified.value) return
  loading.value = true
  window.setTimeout(() => {
    verified.value = true
    loading.value = false
  }, 260)
}

async function submit() {
  if (!username.value.trim() || !password.value.trim()) {
    toast('请输入用户名和密码', 'error')
    return
  }
  if (mode.value === 'account' && !tenant.value.trim()) {
    toast('请输入租户编码', 'error')
    return
  }
  if (!verified.value) {
    toast('请先完成安全验证', 'error')
    return
  }
  loading.value = true
  try {
    await login({
      username: username.value.trim(),
      password: password.value,
      tenant: tenant.value.trim(),
      remember: remember.value,
    })
    toast('登录成功，欢迎回来')
    router.replace(route.query.redirect || '/analytics')
  } catch (error) {
    toast(error?.message || '登录失败，请检查账号、密码和租户编码', 'error')
  } finally {
    loading.value = false
  }
}

const year = new Date().getFullYear()
</script>

<template>
  <div class="login-page">
    <div class="login-left">
      <div class="login-top">
        <router-link to="/" class="login-brand">
          <img src="/logo.svg" alt="SmartCall" />
          <span>SmartCall</span>
        </router-link>
        <div class="login-tools">
          <button class="icon-btn" title="切换主题" @click="toggleTheme">
            <Icon :name="store.theme === 'dark' ? 'sun' : 'moon'" :size="18" />
          </button>
          <button class="icon-btn" title="简体中文"><Icon name="globe" :size="18" /></button>
        </div>
      </div>

      <div class="login-form-wrap">
        <div class="form-head">
          <h1>欢迎回来 <span class="wave">👋</span></h1>
          <p>请输入您的账户信息以开始管理您的项目</p>
        </div>

        <form class="login-form" @submit.prevent="submit">
          <div v-if="mode === 'account'" class="login-field">
            <Icon name="building" :size="17" />
            <input v-model="tenant" placeholder="请输入租户编码" autocomplete="organization" />
          </div>
          <div class="login-field">
            <Icon :name="mode === 'account' ? 'user' : 'phone'" :size="17" />
            <input
              v-model="username"
              :placeholder="mode === 'account' ? '请输入用户名' : '请输入手机号'"
              :autocomplete="mode === 'account' ? 'username' : 'tel'"
            />
          </div>
          <div class="login-field">
            <Icon name="lock" :size="17" />
            <input
              v-model="password"
              :type="showPwd ? 'text' : 'password'"
              placeholder="请输入密码"
              autocomplete="current-password"
            />
            <button type="button" class="pwd-toggle" @click="showPwd = !showPwd">
              <Icon :name="showPwd ? 'eye-off' : 'eye'" :size="16" />
            </button>
          </div>

          <div class="captcha" :class="{ verified }" @click="verify">
            <div class="captcha-fill" :style="{ width: verified ? '100%' : '0%' }"></div>
            <span class="captcha-text">
              <Icon v-if="verified" name="check" :size="14" />
              {{ verified ? '验证通过' : loading ? '正在验证…' : '点击完成安全验证' }}
            </span>
            <span class="captcha-handle" :class="{ done: verified }">
              <Icon :name="verified ? 'check' : 'arrow-right'" :size="15" />
            </span>
          </div>

          <div class="login-row">
            <label class="checkbox">
              <input v-model="remember" type="checkbox" />
              <span>记住账号</span>
            </label>
            <button type="button" class="link" @click="toast('请联系租户管理员重置密码', 'info')">忘记密码？</button>
          </div>

          <button class="btn btn-primary btn-lg btn-block login-submit" type="submit" :disabled="loading">
            <Icon v-if="loading" name="loader" :size="16" class="spin" />
            {{ loading ? '登录中…' : '登录' }}
          </button>

          <button type="button" class="btn btn-outline btn-block phone-btn" @click="mode = mode === 'account' ? 'phone' : 'account'">
            <Icon :name="mode === 'account' ? 'phone' : 'user'" :size="15" />
            {{ mode === 'account' ? '手机号登录' : '账号密码登录' }}
          </button>
        </form>

        <div class="login-hint">
          <span>还没有账号？</span>
          <button class="link" @click="toast('请联系管理员开通账号', 'info')">创建账号</button>
        </div>
        <div class="demo-card">
          <Icon name="shield-check" :size="15" />
          <span>请使用后台管理员账号登录</span>
        </div>
      </div>

      <footer class="login-foot">
        <span>Copyright © {{ year }} qidiangk</span>
        <span class="foot-links">
          <a href="https://qidiangk.com" target="_blank">官网</a>
          <a href="https://qidiangk.com/docs/deploy" target="_blank">文档</a>
          <a href="https://gitee.com/gdzWork" target="_blank">开源</a>
        </span>
      </footer>
    </div>

    <div class="login-right">
      <div class="grid-bg"></div>
      <div class="glow glow-1"></div>
      <div class="glow glow-2"></div>
      <div class="right-content">
        <div class="right-brand">
          <img src="/logo.svg" alt="" />
          <span>SmartCall</span>
          <span class="edition">AI 智能客服呼叫中心</span>
        </div>
        <h2>让每一通电话<br />都被智慧对待</h2>
        <p class="right-sub">大模型 + Asterisk 双引擎，覆盖呼入应答、IVR 编排、智能外呼与坐席协作的全链路客服解决方案。</p>

        <div class="right-metrics">
          <div><strong>99.9%</strong><span>平台可用性</span></div>
          <div><strong>&lt;800ms</strong><span>AI 首响延迟</span></div>
          <div><strong>8kHz</strong><span>电话级采样</span></div>
        </div>

        <div class="mock-dashboard">
          <div class="mock-top">
            <span class="mock-dot red"></span><span class="mock-dot yellow"></span><span class="mock-dot green"></span>
            <span class="mock-title">实时通话监控</span>
            <span class="mock-live"><span class="pulse"></span>LIVE</span>
          </div>
          <div class="mock-body">
            <div class="mock-kpis">
              <div><span>今日呼入</span><strong>1,286</strong><em>+18.4%</em></div>
              <div><span>AI 接待率</span><strong>76.8%</strong><em>+5.2%</em></div>
              <div><span>平均通话</span><strong>02:48</strong><em class="muted">环比持平</em></div>
            </div>
            <div class="mock-chart">
              <div class="chart-bars">
                <span v-for="(h, i) in [34, 48, 40, 62, 55, 78, 66, 88, 72, 94, 82, 70]" :key="i" :style="{ height: h + '%' }"></span>
              </div>
              <div class="chart-line"></div>
            </div>
            <div class="mock-rows">
              <div class="mock-row">
                <span class="ai-tag">AI</span>
                <span>138****6721</span>
                <span class="mock-intent">订单查询</span>
                <span class="mock-status">对话中</span>
              </div>
              <div class="mock-row">
                <span class="human-tag">人工</span>
                <span>159****3382</span>
                <span class="mock-intent">售后咨询</span>
                <span class="mock-status">已转接</span>
              </div>
            </div>
          </div>
        </div>

        <div class="right-foot">
          <Icon name="shield-check" :size="15" />
          <span>多租户隔离 · RBAC 细粒度权限 · 全链路加密</span>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.login-page {
  min-height: 100vh;
  display: grid;
  grid-template-columns: minmax(420px, 46%) 1fr;
  background: var(--card);
}
.login-left {
  display: flex;
  flex-direction: column;
  padding: 22px 40px 18px;
  min-height: 100vh;
}
.login-top {
  display: flex;
  align-items: center;
}
.login-brand {
  display: flex;
  align-items: center;
  gap: 9px;
  font-size: 19px;
  font-weight: 700;
}
.login-brand img {
  width: 34px;
  height: 34px;
}
.login-tools {
  margin-left: auto;
  display: flex;
  gap: 4px;
}
.login-form-wrap {
  width: 100%;
  max-width: 390px;
  margin: auto;
  padding: 24px 0;
}
.form-head h1 {
  font-size: 30px;
  font-weight: 650;
  letter-spacing: 0.2px;
}
.wave {
  display: inline-block;
  animation: wave 1.8s ease-in-out infinite;
  transform-origin: 70% 70%;
}
@keyframes wave {
  0%, 60%, 100% { transform: rotate(0); }
  10%, 30% { transform: rotate(14deg); }
  20%, 40% { transform: rotate(-8deg); }
}
.form-head p {
  margin-top: 8px;
  color: var(--muted);
  font-size: 13.5px;
}
.login-form {
  margin-top: 26px;
  display: flex;
  flex-direction: column;
  gap: 13px;
}
.login-field {
  display: flex;
  align-items: center;
  gap: 10px;
  height: 44px;
  padding: 0 13px;
  border: 1px solid var(--border-strong);
  border-radius: 9px;
  background: var(--card);
  color: var(--muted);
  transition: all 0.16s ease;
}
.login-field:focus-within {
  border-color: var(--primary);
  box-shadow: 0 0 0 3px rgba(47, 107, 255, 0.12);
}
.login-field input {
  flex: 1;
  min-width: 0;
  border: 0;
  outline: none;
  background: transparent;
  font-size: 13.5px;
  color: var(--text);
}
.login-field input::placeholder {
  color: var(--subtle);
}
.pwd-toggle {
  border: 0;
  background: transparent;
  color: var(--subtle);
  padding: 4px;
  display: grid;
  place-items: center;
}
.pwd-toggle:hover {
  color: var(--text-2);
}
.captcha {
  position: relative;
  height: 42px;
  border: 1px solid var(--border-strong);
  border-radius: 9px;
  overflow: hidden;
  display: flex;
  align-items: center;
  justify-content: center;
  cursor: pointer;
  user-select: none;
  background: var(--bg);
}
.captcha-fill {
  position: absolute;
  inset: 0 auto 0 0;
  background: linear-gradient(90deg, #34b96f, #22a75e);
  transition: width 0.3s ease;
}
.captcha-text {
  position: relative;
  z-index: 1;
  display: inline-flex;
  align-items: center;
  gap: 7px;
  font-size: 13px;
  color: var(--text-2);
  font-weight: 500;
}
.captcha.verified {
  border-color: #22a75e;
  background: #22a75e;
}
.captcha.verified .captcha-text {
  color: #fff;
}
.captcha-handle {
  position: absolute;
  z-index: 2;
  right: 3px;
  top: 3px;
  bottom: 3px;
  width: 46px;
  border-radius: 7px;
  background: var(--card);
  color: var(--muted);
  display: grid;
  place-items: center;
  box-shadow: 0 1px 4px rgba(16, 24, 40, 0.18);
  transition: all 0.2s ease;
}
.captcha.verified .captcha-handle {
  background: rgba(255, 255, 255, 0.2);
  color: #fff;
}
.login-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
}
.link {
  border: 0;
  background: none;
  color: var(--primary);
  font-size: 12.5px;
  padding: 0;
}
.link:hover {
  text-decoration: underline;
}
.login-submit {
  margin-top: 3px;
}
.spin {
  animation: spin 0.9s linear infinite;
}
@keyframes spin {
  to { transform: rotate(360deg); }
}
.phone-btn {
  color: var(--text-2);
}
.login-hint {
  margin-top: 18px;
  text-align: center;
  font-size: 12.5px;
  color: var(--muted);
}
.demo-card {
  margin-top: 18px;
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 9px 11px;
  border-radius: 8px;
  background: var(--primary-soft-2);
  border: 1px dashed rgba(47, 107, 255, 0.3);
  color: var(--text-2);
  font-size: 11.5px;
}
.demo-card svg {
  color: var(--primary);
}
.demo-card span {
  flex: 1;
}
.login-foot {
  display: flex;
  justify-content: space-between;
  color: var(--subtle);
  font-size: 11px;
  padding-top: 10px;
}
.foot-links {
  display: flex;
  gap: 14px;
}
.foot-links a:hover {
  color: var(--primary);
}
.login-right {
  position: relative;
  overflow: hidden;
  background: linear-gradient(135deg, #0a1633 0%, #102a6b 45%, #1b4fe0 100%);
  color: #fff;
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 40px;
}
.grid-bg {
  position: absolute;
  inset: 0;
  background-image: linear-gradient(rgba(255, 255, 255, 0.045) 1px, transparent 1px),
    linear-gradient(90deg, rgba(255, 255, 255, 0.045) 1px, transparent 1px);
  background-size: 44px 44px;
  mask-image: radial-gradient(ellipse at 50% 40%, #000 30%, transparent 78%);
}
.glow {
  position: absolute;
  border-radius: 50%;
  filter: blur(10px);
  pointer-events: none;
}
.glow-1 {
  width: 480px;
  height: 480px;
  right: -140px;
  top: -180px;
  background: radial-gradient(circle, rgba(96, 165, 250, 0.38), transparent 65%);
}
.glow-2 {
  width: 420px;
  height: 420px;
  left: -160px;
  bottom: -180px;
  background: radial-gradient(circle, rgba(124, 58, 237, 0.32), transparent 65%);
}
.right-content {
  position: relative;
  z-index: 1;
  width: 100%;
  max-width: 540px;
}
.right-brand {
  display: flex;
  align-items: center;
  gap: 9px;
  font-size: 18px;
  font-weight: 650;
}
.right-brand img {
  width: 30px;
  height: 30px;
  filter: brightness(0) invert(1);
}
.edition {
  margin-left: 6px;
  padding: 3px 8px;
  border: 1px solid rgba(255, 255, 255, 0.22);
  border-radius: 99px;
  font-size: 10.5px;
  color: rgba(255, 255, 255, 0.75);
  font-weight: 400;
}
.right-content h2 {
  margin-top: 38px;
  font-size: clamp(30px, 3.2vw, 44px);
  line-height: 1.25;
  font-weight: 650;
  letter-spacing: 0.5px;
}
.right-sub {
  margin-top: 16px;
  color: rgba(255, 255, 255, 0.68);
  font-size: 13.5px;
  line-height: 1.8;
  max-width: 470px;
}
.right-metrics {
  display: flex;
  gap: 34px;
  margin-top: 26px;
}
.right-metrics div {
  display: flex;
  flex-direction: column;
  gap: 2px;
}
.right-metrics strong {
  font-size: 22px;
  font-weight: 600;
}
.right-metrics span {
  font-size: 11px;
  color: rgba(255, 255, 255, 0.55);
}
.mock-dashboard {
  margin-top: 34px;
  border-radius: 14px;
  background: rgba(255, 255, 255, 0.07);
  border: 1px solid rgba(255, 255, 255, 0.14);
  backdrop-filter: blur(14px);
  overflow: hidden;
  box-shadow: 0 30px 80px -30px rgba(0, 0, 0, 0.65);
}
.mock-top {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 10px 14px;
  border-bottom: 1px solid rgba(255, 255, 255, 0.1);
}
.mock-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
}
.mock-dot.red { background: #ff6b6b; }
.mock-dot.yellow { background: #ffd166; }
.mock-dot.green { background: #4ade80; }
.mock-title {
  margin-left: 8px;
  font-size: 11px;
  color: rgba(255, 255, 255, 0.62);
}
.mock-live {
  margin-left: auto;
  display: inline-flex;
  align-items: center;
  gap: 5px;
  font-size: 9.5px;
  letter-spacing: 0.5px;
  color: #6ee7a8;
}
.pulse {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: #4ade80;
  box-shadow: 0 0 0 0 rgba(74, 222, 128, 0.6);
  animation: pulse 1.6s infinite;
}
@keyframes pulse {
  70% { box-shadow: 0 0 0 6px rgba(74, 222, 128, 0); }
  100% { box-shadow: 0 0 0 0 rgba(74, 222, 128, 0); }
}
.mock-body {
  padding: 16px;
}
.mock-kpis {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 10px;
}
.mock-kpis div {
  background: rgba(255, 255, 255, 0.06);
  border: 1px solid rgba(255, 255, 255, 0.08);
  border-radius: 9px;
  padding: 10px;
  display: flex;
  flex-direction: column;
  gap: 2px;
}
.mock-kpis span {
  font-size: 10px;
  color: rgba(255, 255, 255, 0.55);
}
.mock-kpis strong {
  font-size: 19px;
  font-weight: 600;
}
.mock-kpis em {
  font-style: normal;
  font-size: 9.5px;
  color: #6ee7a8;
}
.mock-kpis em.muted {
  color: rgba(255, 255, 255, 0.45);
}
.mock-chart {
  position: relative;
  height: 92px;
  margin-top: 12px;
  border-radius: 9px;
  background: rgba(255, 255, 255, 0.04);
  border: 1px solid rgba(255, 255, 255, 0.07);
  padding: 14px;
  overflow: hidden;
}
.chart-bars {
  height: 100%;
  display: flex;
  align-items: flex-end;
  gap: 6px;
}
.chart-bars span {
  flex: 1;
  border-radius: 3px 3px 0 0;
  background: linear-gradient(180deg, rgba(125, 179, 255, 0.9), rgba(125, 179, 255, 0.18));
}
.chart-line {
  position: absolute;
  left: 14px;
  right: 14px;
  top: 46%;
  height: 1px;
  background: linear-gradient(90deg, transparent, rgba(110, 231, 168, 0.65), transparent);
}
.mock-rows {
  margin-top: 10px;
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.mock-row {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 10.5px;
  color: rgba(255, 255, 255, 0.72);
  background: rgba(255, 255, 255, 0.04);
  border-radius: 7px;
  padding: 7px 10px;
}
.ai-tag,
.human-tag {
  padding: 1px 6px;
  border-radius: 4px;
  font-size: 9px;
}
.ai-tag { background: rgba(110, 231, 168, 0.16); color: #6ee7a8; }
.human-tag { background: rgba(255, 209, 102, 0.16); color: #ffd166; }
.mock-intent {
  margin-left: auto;
  color: rgba(255, 255, 255, 0.5);
}
.mock-status {
  color: #8ab4ff;
}
.right-foot {
  display: flex;
  align-items: center;
  gap: 7px;
  margin-top: 24px;
  color: rgba(255, 255, 255, 0.45);
  font-size: 11px;
}
@media (max-width: 1000px) {
  .login-page {
    grid-template-columns: 1fr;
  }
  .login-right {
    display: none;
  }
  .login-left {
    min-height: 100vh;
    padding: 20px 24px 16px;
  }
  .login-form-wrap {
    max-width: 420px;
  }
}
@media (max-width: 480px) {
  .login-left {
    padding: 16px 18px 14px;
  }
  .form-head h1 {
    font-size: 25px;
  }
}
</style>
