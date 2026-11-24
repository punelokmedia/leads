import os
import pytest
import requests

BASE_URL = os.environ["TEST_API_URL"].rstrip("/")
MOBILE = os.environ["TEST_MOBILE"]
TEST_OTP = os.environ["TEST_OTP"]

SEND_OTP = f"{BASE_URL}/auth/mobile/request-otp"
VERIFY_OTP = f"{BASE_URL}/auth/mobile/verify-otp"
PROFILE = f"{BASE_URL}/auth/profile"
LOGOUT = f"{BASE_URL}/auth/logout"

TIMEOUT = 15


def post(url, payload, headers=None):
    return requests.post(
        url,
        json=payload,
        headers=headers,
        timeout=TIMEOUT
    )


# TC01 - Valid mobile number
def test_send_otp():
    response = post(
        SEND_OTP,
        {"phoneNumber": MOBILE}
    )

    assert response.status_code == 200


# TC02 - Invalid mobile numbers
@pytest.mark.parametrize("mobile", [
    "",
    "12345",
    "abcdefghij",
    "12345678901",
    "0000000000",
    "@#$%^&*"
])
def test_invalid_mobile(mobile):
    response = post(
        SEND_OTP,
        {"phoneNumber": mobile}
    )

    assert response.status_code in [400, 422]


# TC03 - Missing mobile number
def test_missing_mobile():
    response = post(SEND_OTP, {})

    assert response.status_code in [400, 422]


# TC04 - Complete login flow
def test_complete_login_flow():

    # Step 1 - Send OTP
    send_response = post(
        SEND_OTP,
        {"phoneNumber": MOBILE}
    )

    assert send_response.status_code == 200

    # Step 2 - Verify OTP
    verify_response = post(
        VERIFY_OTP,
        {
            "phoneNumber": MOBILE,
            "otp": TEST_OTP
        }
    )

    assert verify_response.status_code == 200

    data = verify_response.json()

    # Step 3 - Check authentication token
    assert "token" in data
    token = data["token"]

    assert token

    headers = {
        "Authorization": f"Bearer {token}"
    }

    # Step 4 - Fetch user profile
    profile_response = requests.get(
        PROFILE,
        headers=headers,
        timeout=TIMEOUT
    )

    assert profile_response.status_code == 200

    # Step 5 - Prevent OTP reuse
    reuse_response = post(
        VERIFY_OTP,
        {
            "phoneNumber": MOBILE,
            "otp": TEST_OTP
        }
    )

    assert reuse_response.status_code in [
        400, 401, 409, 410
    ]

    # Step 6 - Logout
    logout_response = requests.get(LOGOUT, headers=headers, timeout=TIMEOUT)

    assert logout_response.status_code in [
        200, 204
    ]


# TC05 - Invalid OTP
def test_invalid_otp():

    response = post(
        SEND_OTP,
        {"phoneNumber": MOBILE}
    )

    assert response.status_code == 200

    wrong_otp = (
        "000000"
        if TEST_OTP != "000000"
        else "111111"
    )

    response = post(
        VERIFY_OTP,
        {
            "phoneNumber": MOBILE,
            "otp": wrong_otp
        }
    )

    assert response.status_code in [400, 401]


# TC06 - Invalid OTP format
@pytest.mark.parametrize("otp", [
    "",
    "123",
    "1234567",
    "abcdef",
    "@#$%^&"
])
def test_invalid_otp_format(otp):

    response = post(
        VERIFY_OTP,
        {
            "phoneNumber": MOBILE,
            "otp": otp
        }
    )

    assert response.status_code in [
        400, 401, 422
    ]


# TC07 - Missing authentication token
def test_missing_token():

    response = requests.get(
        PROFILE,
        timeout=TIMEOUT
    )

    assert response.status_code == 401


# TC08 - Invalid authentication token
def test_invalid_token():

    response = requests.get(
        PROFILE,
        headers={
            "Authorization": "Bearer invalid_token"
        },
        timeout=TIMEOUT
    )

    assert response.status_code == 401