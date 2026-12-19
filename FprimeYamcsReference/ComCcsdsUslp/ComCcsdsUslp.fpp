# CCSDS communications stack using USLP (CCSDS 732.1-B-3) transfer frames on both links. It reuses the
# Space Packet layer of Svc/Subtopologies/ComCcsds and replaces its TM/TC transfer frame layer.
module ComCcsdsUslp {

    constant BASE_ID = 0x06000000

    instance frameAccumulator: Svc.FrameAccumulator base id BASE_ID + 0x00000 \
    {
        phase Fpp.ToCpp.Phases.configObjects """
        Svc::FrameDetectors::CcsdsUslpFrameDetector frameDetector;
        """
        phase Fpp.ToCpp.Phases.configComponents """
        ComCcsdsUslp::frameAccumulator.configure(
            ConfigObjects::ComCcsdsUslp_frameAccumulator::frameDetector,
            3,  // Allocation id, distinct from the ComCcsds instances
            ComCcsds::Allocation::memAllocator,
            ComCcsdsConfig::BuffMgr::frameAccumulatorSize
        );
        """
        phase Fpp.ToCpp.Phases.tearDownComponents """
        ComCcsdsUslp::frameAccumulator.cleanup();
        """
    }

    instance deframer: Svc.Ccsds.UslpDeframer base id BASE_ID + 0x01000 \
    {
        phase Fpp.ToCpp.Phases.configComponents """
        // VCID 1, MAP 0: matches the YAMCS UDP_TC_OUT virtual channel
        ComCcsdsUslp::deframer.configure(1, ComCfg::SpacecraftId, 0, false);
        """
    }

    # NOTE: name 'framer' is used for the framer that connects to the Com Adapter Interface
    instance framer: Svc.Ccsds.UslpFramer base id BASE_ID + 0x02000 \
    {
        phase Fpp.ToCpp.Phases.configComponents """
        static_assert(static_cast<FwSizeType>(ComCcsdsConfig::Aggregator::aggregationSize) + 16 <=
                          static_cast<FwSizeType>(ComCfg::UslpFrameFixedSize),
                      "ComCcsdsConfig.Aggregator.aggregationSize must fit the USLP Transfer Frame Data Zone");
        FW_ASSERT(!ComCcsdsConfig::Aggregator::enablePacketSpanning);  // UslpFramer carries whole packets only
        // VCID 1, MAP 0: matches the YAMCS UDP_TM_IN virtual channel
        ComCcsdsUslp::framer.configure(1, ComCfg::SpacecraftId, 0);
        """
    }

    # USLP transfer frame layer: USLP framer (downlink), frame accumulator + USLP deframer (uplink)
    topology UslpFraming {
        instance framer
        instance deframer
        instance frameAccumulator

        connections Uplink {
            frameAccumulator.dataOut -> deframer.dataIn
            deframer.dataReturnOut   -> frameAccumulator.dataReturnIn
        }
    }

    # ComCcsds.SpacePacketFraming + UslpFraming + ComStub. Exposes the same ports as ComCcsds.Subtopology.
    topology Subtopology {
        import ComCcsds.SpacePacketFraming
        import UslpFraming

        instance ComCcsds.comStub

        connections Downlink {
            ComCcsds.SpacePacketFraming.dataOut -> framer.dataIn
            framer.dataReturnOut                -> ComCcsds.SpacePacketFraming.dataReturnIn
            framer.comStatusOut                 -> ComCcsds.SpacePacketFraming.comStatusIn

            framer.dataOut                 -> ComCcsds.comStub.dataIn
            ComCcsds.comStub.dataReturnOut -> framer.dataReturnIn
            ComCcsds.comStub.comStatusOut  -> framer.comStatusIn
        }

        connections Uplink {
            ComCcsds.comStub.dataOut       -> frameAccumulator.dataIn
            frameAccumulator.dataReturnOut -> ComCcsds.comStub.dataReturnIn

            frameAccumulator.bufferAllocate   -> ComCcsds.SpacePacketFraming.bufferGetCallee
            frameAccumulator.bufferDeallocate -> ComCcsds.SpacePacketFraming.bufferSendIn

            deframer.dataOut                          -> ComCcsds.SpacePacketFraming.dataIn
            ComCcsds.SpacePacketFraming.dataReturnOut -> deframer.dataReturnIn
        }

        port commandOut           = ComCcsds.fprimeRouter.commandOut
        port cmdResponseIn        = ComCcsds.fprimeRouter.cmdResponseIn
        port fileUplinkOut        = ComCcsds.fprimeRouter.fileOut
        port fileUplinkReturnIn   = ComCcsds.fprimeRouter.fileBufferReturnIn
        port comPacketQueueIn     = ComCcsds.comQueue.comPacketQueueIn
        port bufferQueueIn        = ComCcsds.comQueue.bufferQueueIn
        port bufferReturnOut      = ComCcsds.comQueue.bufferReturnOut
        port drvReceiveIn         = ComCcsds.comStub.drvReceiveIn
        port drvReceiveReturnOut  = ComCcsds.comStub.drvReceiveReturnOut
        port drvSendOut           = ComCcsds.comStub.drvSendOut
        port drvConnected         = ComCcsds.comStub.drvConnected
        port commsBufferGetCallee = ComCcsds.commsBufferManager.bufferGetCallee
        port commsBufferSendIn    = ComCcsds.commsBufferManager.bufferSendIn
        port comQueueRun          = ComCcsds.comQueue.run
        port aggregatorTimeout    = ComCcsds.aggregator.timeout
        port bufferManagerSchedIn = ComCcsds.commsBufferManager.schedIn
    }
}
