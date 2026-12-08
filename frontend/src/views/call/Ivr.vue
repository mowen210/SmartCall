<script setup>
import { computed, onMounted, onUnmounted, reactive, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { api } from '@/api'
import { toast } from '@/store'

const NODE_W = 168
const NODE_H = 70
const palette = [
  { type: 'say', title: '语音播放', icon: 'volume', color: '#2f6bff' },
  { type: 'answer', title: '语音收集', icon: 'mic', color: '#0891b2' },
  { type: 'received', title: 'DTMF 收号', icon: 'grid', color: '#0891b2' },
  { type: 'intention', title: '意图识别', icon: 'sparkles', color: '#7c3aed' },
  { type: 'agent', title: '智能体对话', icon: 'bot', color: '#2f6bff' },
  { type: 'condition', title: '条件分支', icon: 'git-branch', color: '#d97706' },
  { type: 'extract', title: '信息提取', icon: 'file-text', color: '#7c3aed' },
  { type: 'service', title: 'HTTP 服务', icon: 'globe', color: '#0ea5e9' },
  { type: 'script', title: '脚本执行', icon: 'code', color: '#475569' },
  { type: 'transfer', title: '转人工', icon: 'headphones', color: '#e5484d' },
  { type: 'child', title: '子流程', icon: 'folder', color: '#64748b' },
  { type: 'variable', title: '变量赋值', icon: 'braces', color: '#475569' },
  { type: 'sms', title: '发送短信', icon: 'message-square', color: '#16a34a' },
  { type: 'hangup', title: '挂断', icon: 'phone-missed', color: '#64748b' },
]

const DEFAULT_NODES = [
  { id: 'start', type: 'start', title: '开始', desc: '来电接入', x: 30, y: 240, icon: 'phone-incoming', color: '#16a34a' },
  { id: 'welcome', type: 'say', title: '欢迎语', desc: '播放欢迎语音', x: 240, y: 240, icon: 'volume', color: '#2f6bff' },
  { id: 'answer', type: 'answer', title: '语音收集', desc: 'ASR 实时识别', x: 450, y: 240, icon: 'mic', color: '#0891b2' },
  { id: 'intent', type: 'intention', title: '意图识别', desc: '大模型意图分类', x: 660, y: 240, icon: 'sparkles', color: '#7c3aed' },
  { id: 'cond', type: 'condition', title: '条件分支', desc: 'intent == 售后', x: 870, y: 240, icon: 'git-branch', color: '#d97706' },
  { id: 'agent', type: 'agent', title: '智能体对话', desc: '售后专员小安', x: 1090, y: 100, icon: 'bot', color: '#2f6bff' },
  { id: 'transfer', type: 'transfer', title: '转人工', desc: '售后一组', x: 1090, y: 380, icon: 'headphones', color: '#e5484d' },
  { id: 'hangup', type: 'hangup', title: '挂断', desc: '播放结束语', x: 1310, y: 240, icon: 'phone-missed', color: '#64748b' },
]

const DEFAULT_LINKS = [
  { from: 'start', to: 'welcome', label: '' },
  { from: 'welcome', to: 'answer', label: '' },
  { from: 'answer', to: 'intent', label: '' },
  { from: 'intent', to: 'cond', label: '' },
  { from: 'cond', to: 'agent', label: '售后' },
  { from: 'cond', to: 'transfer', label: '其他' },
  { from: 'agent', to: 'hangup', label: '' },
  { from: 'transfer', to: 'hangup', label: '' },
]

const flows = ref([])
const nodes = reactive(DEFAULT_NODES.map((n) => ({ ...n })))
const links = reactive(DEFAULT_LINKS.map((l) => ({ ...l })))
const selectedId = ref('welcome')
const activeFlow = ref(null)
const zoom = ref(1)
const publishStatus = ref('已发布')
const showPalette = ref(true)

const selected = computed(() => nodes.find((n) => n.id === selectedId.value))

const paths = computed(() =>
  links.map((l, i) => {
    const a = nodes.find((n) => n.id === l.from)
    const b = nodes.find((n) => n.id === l.to)
    if (!a || !b) return null
    const x1 = a.x + NODE_W
    const y1 = a.y + NODE_H / 2
    const x2 = b.x
    const y2 = b.y + NODE_H / 2
    const dx = Math.max(40, Math.abs(x2 - x1) * 0.45)
    const d = `M${x1},${y1} C${x1 + dx},${y1} ${x2 - dx},${y2} ${x2},${y2}`
    return { d, label: l.label, lx: (x1 + x2) / 2, ly: (y1 + y2) / 2, key: i }
  }).filter(Boolean),
)

let drag = null

function startDrag(e, node) {
  if (e.button !== 0) return
  selectedId.value = node.id
  drag = { node, sx: e.clientX, sy: e.clientY, ox: node.x, oy: node.y }
  window.addEventListener('mousemove', onDrag)
  window.addEventListener('mouseup', endDrag)
}

function onDrag(e) {
  if (!drag) return
  drag.node.x = Math.max(0, Math.round(drag.ox + (e.clientX - drag.sx) / zoom.value))
  drag.node.y = Math.max(0, Math.round(drag.oy + (e.clientY - drag.sy) / zoom.value))
}

function endDrag() {
  drag = null
  window.removeEventListener('mousemove', onDrag)
  window.removeEventListener('mouseup', endDrag)
}

function addNode(p) {
  const id = `${p.type}-${Date.now()}`
  nodes.push({
    id, type: p.type, title: p.title, desc: '点击配置节点', icon: p.icon, color: p.color,
    x: 200 + ((nodes.length * 60) % 500), y: 460,
  })
  links.push({ from: 'cond', to: id, label: '' })
  selectedId.value = id
  toast(`已添加「${p.title}」节点`)
}

async function load() {
  try {
    const data = await api.callList('ivrRoutes')
    flows.value = Array.isArray(data) ? data : []
    if (flows.value.length) selectFlow(flows.value[0], true)
  } catch (error) {
    toast(error.message || 'IVR 流程加载失败', 'error')
  }
}

onMounted(load)

function selectFlow(f, silent = false) {
  activeFlow.value = f.id
  publishStatus.value = f.status
  let graph = null
  if (f.flow) {
    try {
      graph = typeof f.flow === 'string' ? JSON.parse(f.flow) : f.flow
    } catch {
      graph = null
    }
  }
  const nextNodes = Array.isArray(graph?.nodes) && graph.nodes.length ? graph.nodes : DEFAULT_NODES
  const nextLinks = Array.isArray(graph?.links) ? graph.links : DEFAULT_LINKS
  nodes.splice(0, nodes.length, ...nextNodes.map((n) => ({ ...n })))
  links.splice(0, links.length, ...nextLinks.map((l) => ({ ...l })))
  selectedId.value = nodes.some((n) => n.id === 'welcome') ? 'welcome' : nodes[0]?.id
  f.nodes = nodes.length
  if (!silent) toast(`已切换到「${f.name}」`, 'info')
}

async function persist(nextStatus) {
  const flow = flows.value.find((f) => f.id === activeFlow.value)
  if (!flow) {
    toast('请先创建流程', 'error')
    return
  }
  try {
    await api.callUpdate('ivrRoutes', flow.id, {
      name: flow.name,
      code: flow.code,
      sort: flow.sort,
      status: nextStatus,
      flow: JSON.stringify({ nodes, links }),
    })
    publishStatus.value = nextStatus
    toast(nextStatus === '已发布' ? '流程已发布，新来电将使用最新版本' : '流程草稿已保存到数据库')
    await load()
  } catch (error) {
    toast(error.message || '流程保存失败', 'error')
  }
}

function save() {
  persist('草稿')
}

function publish() {
  persist('已发布')
}

async function createFlow() {
  const name = window.prompt('请输入流程名称', '新呼入流程')
  if (!name) return
  try {
    await api.callCreate('ivrRoutes', {
      name,
      code: `IVR_${Date.now()}`,
      sort: 0,
      status: '草稿',
      flow: JSON.stringify({ nodes: DEFAULT_NODES, links: DEFAULT_LINKS }),
    })
    toast('流程已创建')
    await load()
  } catch (error) {
    toast(error.message || '流程创建失败', 'error')
  }
}

function zoomIn() {
  zoom.value = Math.min(1.4, +(zoom.value + 0.1).toFixed(1))
}
function zoomOut() {
  zoom.value = Math.max(0.6, +(zoom.value - 0.1).toFixed(1))
}

function removeNode(node) {
  if (node.id === 'start') {
    toast('开始节点不可删除', 'error')
    return
  }
  const idx = nodes.findIndex((n) => n.id === node.id)
  if (idx >= 0) nodes.splice(idx, 1)
  for (let i = links.length - 1; i >= 0; i--) {
    if (links[i].from === node.id || links[i].to === node.id) links.splice(i, 1)
  }
  selectedId.value = 'welcome'
  toast('节点已删除')
}

function autoLayout() {
  nodes.forEach((n, i) => {
    n.x = 40 + (i % 4) * 210
    n.y = 80 + Math.floor(i / 4) * 150
  })
  toast('已自动整理节点')
}

onUnmounted(() => {
  window.removeEventListener('mousemove', onDrag)
  window.removeEventListener('mouseup', endDrag)
})
</script>

<template>
  <div class="page ivr-page">
    <div class="page-head">
      <div class="page-title-icon"><Icon name="git-branch" :size="20" /></div>
      <div>
        <h1>IVR 路由</h1>
        <p>可视化编排呼入流程，支持语音、意图识别、智能体、条件分支与转人工。</p>
      </div>
      <div class="page-actions">
        <span class="badge" :class="publishStatus === '已发布' ? 'badge-success' : 'badge-warning'">
          <span class="dot"></span>{{ publishStatus }}
        </span>
        <button class="btn" @click="save"><Icon name="save" :size="14" />保存草稿</button>
        <button class="btn btn-primary" @click="publish"><Icon name="send" :size="14" />发布流程</button>
      </div>
    </div>

    <div class="ivr-shell card">
      <aside class="flow-side">
        <div class="side-title">流程列表<button class="icon-btn" @click="createFlow"><Icon name="plus" :size="14" /></button></div>
        <div class="flow-list">
          <button v-for="f in flows" :key="f.id" class="flow-item" :class="{ active: activeFlow === f.id }" @click="selectFlow(f)">
            <span class="flow-ico"><Icon name="git-branch" :size="14" /></span>
            <span class="flow-info">
              <span class="flow-name">{{ f.name }}</span>
              <span class="flow-meta">{{ f.nodes }} 个节点 · {{ f.updated.slice(5, 16) }}</span>
            </span>
            <span class="flow-status" :class="f.status === '已发布' ? 'ok' : 'draft'">{{ f.status }}</span>
          </button>
        </div>
        <div class="side-title palette-title">
          节点库
          <button class="icon-btn" @click="showPalette = !showPalette"><Icon :name="showPalette ? 'chevron-up' : 'chevron-down'" :size="14" /></button>
        </div>
        <div v-show="showPalette" class="palette">
          <button v-for="p in palette" :key="p.type" class="palette-item" @click="addNode(p)">
            <span class="palette-ico" :style="{ color: p.color, background: p.color + '14' }"><Icon :name="p.icon" :size="14" /></span>
            <span>{{ p.title }}</span>
            <Icon name="plus" :size="12" class="palette-add" />
          </button>
        </div>
      </aside>

      <div class="canvas-wrap">
        <div class="canvas-toolbar">
          <div class="flow-current">
            <Icon name="git-branch" :size="15" />
            <strong>{{ flows.find((f) => f.id === activeFlow)?.name }}</strong>
            <span class="text-xs muted">{{ nodes.length }} 节点 · {{ links.length }} 连线</span>
          </div>
          <div class="canvas-tools">
            <button class="icon-btn" title="整理节点" @click="autoLayout"><Icon name="move" :size="15" /></button>
            <span class="tool-sep"></span>
            <button class="icon-btn" title="缩小" @click="zoomOut"><Icon name="minus" :size="15" /></button>
            <span class="zoom-text">{{ Math.round(zoom * 100) }}%</span>
            <button class="icon-btn" title="放大" @click="zoomIn"><Icon name="plus" :size="15" /></button>
            <span class="tool-sep"></span>
            <button class="icon-btn" title="测试流程" @click="toast('流程测试已启动，请拨打 400-800-1024 体验')"><Icon name="play" :size="15" /></button>
          </div>
        </div>

        <div class="canvas-scroll">
          <div class="canvas" :style="{ width: 1520 + 'px', height: 560 + 'px' }">
            <div class="stage" :style="{ transform: `scale(${zoom})` }">
              <svg class="links" width="1520" height="560">
                <defs>
                  <marker id="arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="6" markerHeight="6" orient="auto">
                    <path d="M0,0 L10,5 L0,10 z" fill="#9aa8c2" />
                  </marker>
                </defs>
                <g v-for="p in paths" :key="p.key">
                  <path :d="p.d" class="link-path" marker-end="url(#arrow)" />
                  <g v-if="p.label">
                    <rect :x="p.lx - 17" :y="p.ly - 9" width="34" height="18" rx="9" class="link-label-bg" />
                    <text :x="p.lx" :y="p.ly + 4" text-anchor="middle" class="link-label">{{ p.label }}</text>
                  </g>
                </g>
              </svg>

              <div
                v-for="n in nodes"
                :key="n.id"
                class="node"
                :class="{ selected: selectedId === n.id, start: n.type === 'start' }"
                :style="{ left: n.x + 'px', top: n.y + 'px', '--node-color': n.color }"
                @mousedown="startDrag($event, n)"
                @click="selectedId = n.id"
              >
                <div class="node-head">
                  <span class="node-ico"><Icon :name="n.icon" :size="14" /></span>
                  <span class="node-title">{{ n.title }}</span>
                  <span class="node-type">{{ n.type }}</span>
                </div>
                <div class="node-desc">{{ n.desc }}</div>
                <span class="port port-in"></span>
                <span class="port port-out"></span>
                <span class="node-handle"><Icon name="move" :size="10" /></span>
              </div>
            </div>
          </div>
        </div>
      </div>

      <aside class="config-side">
        <div class="side-title">节点配置<button class="icon-btn" @click="selected && removeNode(selected)" title="删除节点"><Icon name="trash" :size="14" /></button></div>
        <div v-if="selected" class="config-body">
          <div class="config-node">
            <span class="config-ico" :style="{ color: selected.color, background: selected.color + '14' }"><Icon :name="selected.icon" :size="16" /></span>
            <div>
              <div class="strong">{{ selected.title }}</div>
              <div class="text-xs muted">类型 {{ selected.type }} · ID {{ selected.id }}</div>
            </div>
          </div>
          <div class="field"><label>节点名称</label><input v-model="selected.title" class="input" /></div>
          <div class="field"><label>节点描述</label><input v-model="selected.desc" class="input" /></div>

          <template v-if="selected.type === 'say'">
            <div class="field"><label>播报内容</label><textarea class="textarea" style="min-height: 90px">您好，欢迎致电 SmartCall 客服中心。业务查询请按 1，售后咨询请按 2，人工服务请按 0。</textarea></div>
            <div class="field"><label>音色</label><select class="select"><option>Cherry · 亲和女声</option><option>Serena · 温柔女声</option></select></div>
            <div class="field"><label>允许打断</label><div class="inline"><button class="switch on"></button><span class="text-xs muted">客户说话时立即停止播报</span></div></div>
          </template>
          <template v-else-if="selected.type === 'answer'">
            <div class="field"><label>识别超时（秒）</label><input class="input" value="6" /></div>
            <div class="field"><label>结束符</label><input class="input" value="#" /></div>
            <div class="field"><label>最大录音时长（秒）</label><input class="input" value="30" /></div>
          </template>
          <template v-else-if="selected.type === 'intention'">
            <div class="field"><label>识别模型</label><select class="select"><option>qwen-plus</option><option>deepseek-chat</option></select></div>
            <div class="field"><label>意图列表</label><textarea class="textarea">售后咨询\n订单查询\n业务办理\n投诉建议</textarea></div>
            <div class="field"><label>置信度阈值</label><input class="input" value="0.75" /></div>
          </template>
          <template v-else-if="selected.type === 'agent'">
            <div class="field"><label>绑定智能体</label><select class="select"><option>售后专员小安</option><option>智能客服小智</option></select></div>
            <div class="field"><label>最大对话轮数</label><input class="input" value="20" /></div>
            <div class="field"><label>转人工条件</label><textarea class="textarea">客户明确要求人工\n连续 2 次未识别意图\n负面情绪评分低于 -0.6</textarea></div>
          </template>
          <template v-else-if="selected.type === 'condition'">
            <div class="field"><label>条件表达式</label><textarea class="textarea mono" style="min-height: 90px">$intent == '售后'</textarea></div>
            <div class="field"><label>真分支</label><input class="input" value="智能体对话" /></div>
            <div class="field"><label>假分支</label><input class="input" value="转人工" /></div>
          </template>
          <template v-else-if="selected.type === 'transfer'">
            <div class="field"><label>目标坐席组</label><select class="select"><option>售后一组</option><option>售后二组</option><option>VIP 专线</option></select></div>
            <div class="field"><label>分配策略</label><select class="select"><option>轮询</option><option>最少接听</option><option>技能优先</option></select></div>
            <div class="field"><label>排队提示音</label><select class="select"><option>默认排队音乐</option></select></div>
          </template>
          <template v-else-if="selected.type === 'hangup'">
            <div class="field"><label>结束语</label><textarea class="textarea">感谢您的来电，祝您生活愉快，再见。</textarea></div>
          </template>
          <template v-else-if="selected.type === 'start'">
            <div class="hint-box">流程入口节点，接收 Asterisk 呼入事件并初始化会话上下文。</div>
          </template>
          <template v-else>
            <div class="field"><label>节点参数</label><textarea class="textarea" placeholder="JSON 参数配置"></textarea></div>
          </template>

          <div class="config-actions">
            <button class="btn btn-block" @click="toast('节点配置已应用')">应用配置</button>
          </div>
        </div>
        <div v-else class="empty">请选择一个节点</div>
      </aside>
    </div>
  </div>
</template>

<style scoped>
.ivr-page { max-width: none; }
.page-title-icon { width: 40px; height: 40px; border-radius: 10px; background: var(--primary-soft); color: var(--primary); display: grid; place-items: center; flex-shrink: 0; }
.ivr-shell { display: grid; grid-template-columns: 204px minmax(0, 1fr) 276px; height: calc(100vh - 168px); min-height: 600px; overflow: hidden; }
.flow-side, .config-side { display: flex; flex-direction: column; min-height: 0; background: var(--card); }
.flow-side { border-right: 1px solid var(--border); }
.config-side { border-left: 1px solid var(--border); }
.side-title { display: flex; align-items: center; padding: 11px 12px; font-size: 11.5px; font-weight: 600; color: var(--muted); letter-spacing: 0.3px; }
.side-title .icon-btn { margin-left: auto; width: 24px; height: 24px; }
.flow-list { padding: 0 8px 8px; display: flex; flex-direction: column; gap: 3px; }
.flow-item { display: flex; align-items: center; gap: 8px; padding: 8px; border: 1px solid transparent; background: transparent; border-radius: 8px; text-align: left; }
.flow-item:hover { background: var(--bg); }
.flow-item.active { background: var(--primary-soft); border-color: rgba(47, 107, 255, 0.18); }
.flow-ico { width: 26px; height: 26px; border-radius: 7px; background: var(--card); color: var(--muted); display: grid; place-items: center; flex-shrink: 0; }
.flow-item.active .flow-ico { color: var(--primary); }
.flow-info { display: flex; flex-direction: column; min-width: 0; flex: 1; }
.flow-name { font-size: 11.5px; color: var(--text); font-weight: 500; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.flow-meta { font-size: 9px; color: var(--subtle); margin-top: 1px; }
.flow-status { font-size: 8.5px; padding: 1px 4px; border-radius: 3px; }
.flow-status.ok { background: var(--success-soft); color: var(--success); }
.flow-status.draft { background: var(--warning-soft); color: var(--warning); }
.palette-title { border-top: 1px solid var(--border); margin-top: 4px; }
.palette { flex: 1; overflow-y: auto; padding: 0 8px 10px; display: flex; flex-direction: column; gap: 1px; }
.palette-item { display: flex; align-items: center; gap: 8px; border: 0; background: transparent; border-radius: 7px; padding: 6px 8px; font-size: 11.5px; color: var(--text-2); text-align: left; }
.palette-item:hover { background: var(--bg); color: var(--text); }
.palette-ico { width: 24px; height: 24px; border-radius: 6px; display: grid; place-items: center; flex-shrink: 0; }
.palette-add { margin-left: auto; color: var(--subtle); opacity: 0; }
.palette-item:hover .palette-add { opacity: 1; }
.canvas-wrap { display: flex; flex-direction: column; min-width: 0; background: var(--bg); }
.canvas-toolbar { height: 44px; display: flex; align-items: center; padding: 0 12px; border-bottom: 1px solid var(--border); background: var(--card); gap: 12px; flex-shrink: 0; }
.flow-current { display: flex; align-items: center; gap: 7px; color: var(--muted); font-size: 12px; }
.flow-current strong { color: var(--text); font-size: 12.5px; }
.canvas-tools { margin-left: auto; display: flex; align-items: center; gap: 2px; }
.tool-sep { width: 1px; height: 16px; background: var(--border); margin: 0 5px; }
.zoom-text { font-size: 11px; color: var(--muted); width: 36px; text-align: center; font-variant-numeric: tabular-nums; }
.canvas-scroll { flex: 1; overflow: auto; padding: 20px; }
.canvas { position: relative; border-radius: 12px; background-color: var(--card); background-image: radial-gradient(circle, rgba(122, 140, 170, 0.22) 1px, transparent 1px); background-size: 18px 18px; box-shadow: inset 0 0 0 1px var(--border); overflow: hidden; }
.stage { position: absolute; inset: 0; transform-origin: 0 0; }
.links { position: absolute; left: 0; top: 0; pointer-events: none; }
.link-path { fill: none; stroke: #9aa8c2; stroke-width: 1.5; }
.link-label-bg { fill: var(--card); stroke: var(--border); }
.link-label { font-size: 9.5px; fill: var(--muted); }
.node { position: absolute; width: 168px; height: 70px; border-radius: 9px; background: var(--card); border: 1px solid var(--border-strong); box-shadow: 0 2px 8px -4px rgba(16, 24, 40, 0.18); padding: 9px 11px; cursor: grab; user-select: none; transition: box-shadow 0.15s, border-color 0.15s; border-left: 3px solid var(--node-color); }
.node:hover { border-color: var(--node-color); box-shadow: 0 6px 16px -8px rgba(16, 24, 40, 0.3); }
.node.selected { border-color: var(--primary); box-shadow: 0 0 0 3px rgba(47, 107, 255, 0.14), 0 8px 20px -10px rgba(16, 24, 40, 0.3); }
.node-head { display: flex; align-items: center; gap: 6px; }
.node-ico { width: 22px; height: 22px; border-radius: 6px; display: grid; place-items: center; background: color-mix(in srgb, var(--node-color) 12%, transparent); color: var(--node-color); flex-shrink: 0; }
.node-title { font-size: 11.5px; font-weight: 600; color: var(--text); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.node-type { margin-left: auto; font-size: 8px; color: var(--subtle); text-transform: uppercase; }
.node-desc { font-size: 10px; color: var(--muted); margin-top: 6px; padding-left: 28px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.port { position: absolute; width: 8px; height: 8px; border-radius: 50%; background: var(--card); border: 1.5px solid #9aa8c2; top: 50%; margin-top: -4px; }
.port-in { left: -5px; }
.port-out { right: -5px; }
.node.selected .port { border-color: var(--primary); }
.node-handle { position: absolute; right: 4px; bottom: 3px; color: var(--subtle); opacity: 0; }
.node:hover .node-handle { opacity: 1; }
.config-body { padding: 0 14px 16px; overflow-y: auto; flex: 1; display: flex; flex-direction: column; gap: 12px; }
.config-node { display: flex; align-items: center; gap: 9px; padding: 9px 10px; border-radius: 8px; background: var(--card-2); border: 1px solid var(--border); }
.config-ico { width: 32px; height: 32px; border-radius: 8px; display: grid; place-items: center; }
.config-actions { margin-top: auto; padding-top: 10px; }
.config-body .field > label { font-size: 11px; }
.config-body .input, .config-body .select { height: 31px; font-size: 12px; }
.config-body .textarea { font-size: 11.5px; min-height: 70px; }
@media (max-width: 1200px) {
  .ivr-shell { grid-template-columns: 180px minmax(0, 1fr); }
  .config-side { display: none; }
}
</style>
