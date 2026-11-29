const { PHASE_DEVELOPMENT_SERVER } = require('next/constants')

/** @returns {import('next').NextConfig} */
module.exports = (phase) => ({
  reactStrictMode: true,
  ...(phase === PHASE_DEVELOPMENT_SERVER && process.env.NEXT_DOCKER_DEV === '1'
    ? { distDir: '.next-docker' }
    : {}),
})
