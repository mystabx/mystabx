<script setup lang="ts">
export type PaidPill = { label: string; strong?: string };

withDefaults(
  defineProps<{
    variant?: "full" | "compact";
    coverSrc?: string;
    coverAlt?: string;
    eyebrow?: string;
    title?: string;
    titleEm?: string;
    /** Optional compact meta chip (e.g. points balance). */
    stat?: string;
    description?: string;
    pills?: PaidPill[];
    primaryLabel?: string;
    secondaryLabel?: string;
    secondaryHref?: string;
  }>(),
  {
    variant: "full",
    coverSrc: "/playbook-cover.webp",
    coverAlt: "The Mystabx Playbook",
    eyebrow: "mystabx · 搭建手册 / 会员权益",
    title: "The Mystabx",
    titleEm: "Playbook",
    description:
      "从仿真到实盘前检查的搭建手册与会员权益说明：架构图、CTP 对接清单、命令与配置模板。付费档位解锁完整指南与积分兑折扣。",
    pills: () => [
      { strong: "手册", label: "章节" },
      { strong: "CTP", label: "对接清单" },
      { strong: "Lite/Pro/Ultra", label: "权益" },
      { label: "积分兑折扣" },
    ],
    primaryLabel: "查看权益 / 升级",
    secondaryLabel: "打开搭建手册",
    secondaryHref: "#/playbook/architecture",
  },
);

const emit = defineEmits<{
  primary: [];
}>();
</script>

<template>
  <section
    class="paid-card"
    :class="variant === 'compact' ? 'is-compact' : 'is-full'"
    :aria-labelledby="variant === 'full' ? 'paid-card-h' : undefined"
  >
    <img
      v-if="variant === 'full'"
      class="paid-cover"
      :src="coverSrc"
      :alt="coverAlt"
      width="150"
      height="214"
      draggable="false"
    />
    <div class="paid-body">
      <p class="paid-eyebrow">{{ eyebrow }}</p>
      <h2 v-if="variant === 'full'" id="paid-card-h" class="paid-title">
        {{ title }} <em>{{ titleEm }}</em>
      </h2>
      <b v-else class="paid-title-sm">{{ title }} <em>{{ titleEm }}</em></b>
      <p v-if="variant === 'compact' && stat" class="paid-stat">{{ stat }}</p>
      <p class="paid-desc">{{ description }}</p>
      <div v-if="variant === 'full' && pills?.length" class="paid-pills">
        <span v-for="(p, i) in pills" :key="i">
          <b v-if="p.strong">{{ p.strong }}</b>
          {{ p.label }}
        </span>
      </div>
      <div class="paid-cta">
        <button type="button" class="btn btn-primary" @click="emit('primary')">
          {{ primaryLabel }}
          <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <path d="M5 12h14M13 6l6 6-6 6" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
        </button>
        <a v-if="secondaryLabel" class="sec-more" :href="secondaryHref">{{ secondaryLabel }}</a>
      </div>
    </div>
  </section>
</template>
