const express = require('express');
const multer = require('multer');
const paperController = require('../controllers/paperController');
const { requireAuth } = require('../middleware/authMiddleware');

const router = express.Router();

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 10 * 1024 * 1024 }, // 10 MB max
});

// Public Bloom's Taxonomy reference metadata
router.get('/taxonomy', paperController.getTaxonomyMetadata);

// Authenticated, owner-scoped paper & enhancement endpoints
router.get('/papers', requireAuth, paperController.getAllPapers);
router.get('/papers/:id', requireAuth, paperController.getPaper);
router.post('/papers/upload', requireAuth, upload.single('file'), paperController.uploadAndAuditPaper);
router.post('/questions/enhance', requireAuth, paperController.requestEnhancement);
router.patch('/papers/:id/questions/:qid', requireAuth, paperController.acceptOrEditQuestion);
router.post('/papers/:id/submit', requireAuth, paperController.submitPaperToHod);
router.get('/papers/:id/export', requireAuth, paperController.exportPaperReport);

module.exports = router;
