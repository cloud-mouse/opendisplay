package app.opendisplay.android.video

import app.opendisplay.android.protocol.AnnexB
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder

class DecoderInputTest {
    @Test fun rateHintRequiresValidStreamAndSupportedOptIn() {
        assertEquals(60, decoderOperatingRate(60, true, 23))
        assertEquals(240, decoderOperatingRate(240, true, 36))
        assertNull(decoderOperatingRate(60, true, 22))
        assertNull(decoderOperatingRate(60, false, 36))
        for (invalid in listOf(-1, 0, 241, Int.MAX_VALUE)) {
            assertNull(decoderOperatingRate(invalid, true, 36))
        }
    }

    @Test fun slicesGoDirectlyToCodecWithFourByteStartCodes() {
        val nalus = listOf(byteArrayOf(0x65, 0x32), byteArrayOf(0x41))
        val expected = byteArrayOf(0, 0, 0, 1, 0x65, 0x32, 0, 0, 0, 1, 0x41)
        val buffer = ByteBuffer.allocateDirect(expected.size + 1).order(ByteOrder.LITTLE_ENDIAN)
        buffer.put(0x55)
        assertEquals(expected.size, AnnexB.joinedSize(nalus))
        AnnexB.writeTo(buffer, nalus)
        assertEquals(0, buffer.remaining())
        buffer.flip()
        assertEquals(0x55.toByte(), buffer.get())
        assertArrayEquals(expected, ByteArray(expected.size).also { buffer.get(it) })
        assertArrayEquals(expected, AnnexB.join(nalus))
    }

    @Test fun noSlicesWriteNothing() {
        assertEquals(0, AnnexB.joinedSize(emptyList()))
        AnnexB.writeTo(ByteBuffer.allocate(0), emptyList())
    }
}
